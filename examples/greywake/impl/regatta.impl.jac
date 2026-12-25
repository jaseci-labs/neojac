impl read_message(data: bytes) -> any {
    try {
        message: any = json.loads(data.decode());
    } except ValueError {
        raise ConnectionError("expected a race message");
    }
    if not isinstance(message, dict) {
        raise ConnectionError("expected a race message");
    }
    return message;
}

impl write_message(message: dict[str, any]) -> bytes {
    return json.dumps(message, separators=(",", ":")).encode();
}

impl Race.board(now: float) -> Seat | None {
    if self.started > 0 {
        return None;
    }
    taken = self.crew();
    for lane in range(SEATS) {
        if lane not in taken {
            seat = Seat(lane, now);
            self.seats = sorted(
                [s for s in self.seats if s.lane != lane] + [seat],
                key=lambda (s: Seat) -> int { return s.lane; },
            );
            return seat;
        }
    }
    return None;
}

impl Race.crew -> list[int] {
    return [seat.lane for seat in self.seats if not seat.away];
}

impl Race.start(seat: Seat, now: float) -> bool {
    crew = self.crew();
    if self.started > 0 or len(crew) < 2 or seat.lane != crew[0] {
        return False;
    }
    self.seats = [s for s in self.seats if not s.away];
    self.started = now + 3;
    return True;
}

impl Race.steer(seat: Seat, move: int, now: float) {
    self.advance(now);
    seat.move = move;
    seat.heard = now;
}

impl Race.leave(seat: Seat) {
    seat.away = True;
    seat.move = 0;
}

impl Race.advance(now: float) -> int {
    if not self.started {
        return 0;
    }
    tick = min(TICKS, math.floor((now - self.started) * 60 + 0.000001));
    for seat in self.seats {
        held = min(tick, math.floor((seat.heard + CUTOFF - self.started) * 60));
        while len(seat.inputs) < held {
            seat.inputs.append(seat.move);
        }
        while len(seat.inputs) < tick {
            seat.inputs.append(0);
        }
    }
    return tick;
}

impl Race.standing(seat: Seat, now: float) -> dict[str, any] {
    crew = self.crew();
    if not self.started {
        return {"phase": "Lobby", "code": self.code, "lane": seat.lane, "lanes": crew};
    }
    tick = self.advance(now);
    if tick < 0 {
        return {"phase": "Countdown", "tick": tick, "lanes": crew};
    }
    first = seat.sent;
    seat.sent = min(tick, first + PAGE);
    return {
        "phase": "Finished" if seat.sent >= TICKS else "Racing",
        "first": first,
        "lane": [s.lane for s in self.seats].index(seat.lane),
        "lanes": [i for (i, s) in enumerate(self.seats) if not s.away],
        "streams": [s.inputs[first:seat.sent] for s in self.seats],
    };
}

impl Harbormaster.welcome(wire: Channel, now: float) {
    self.crews.append(Crew(wire, now));
}

impl Harbormaster.seat(crew: Crew, code: str, now: float) -> str {
    if crew.race is not None {
        return "You already have a place.";
    }
    if code {
        race = self.races.get(code);
        if race is None {
            return "No open race with that code.";
        }
    } else {
        if len(self.races) >= ROOM_LIMIT {
            return "All rooms are busy.";
        }
        name = secrets.token_hex(3).upper();
        while name in self.races {
            name = secrets.token_hex(3).upper();
        }
        race = Race(name);
        self.races[name] = race;
    }
    place = race.board(now);
    if place is None {
        return "That race is full or has started.";
    }
    crew.race = race;
    crew.seat = place;
    return "";
}

impl Harbormaster.heed(crew: Crew, message: any, now: float) {
    crew.heard = now;
    sent: any = message.get("sent");
    if isinstance(sent, int) {
        crew.wire.send(write_message({"echo": sent}));
    }
    if "board" in message {
        refusal = self.seat(crew, str(message["board"]).strip().upper()[:16], now);
        if refusal {
            crew.wire.send(write_message({"phase": "Closed", "note": refusal}));
        }
    }
    race = crew.race;
    seat = crew.seat;
    if race is None or seat is None {
        return;
    }
    if message.get("start") {
        race.start(seat, now);
    }
    move: any = message.get("move");
    if isinstance(move, int) {
        if not -4 <= int(move) <= 4 {
            raise ConnectionError("expected a move between -4 and 4");
        }
        race.steer(seat, int(move), now);
    }
}

impl Harbormaster.step(now: float) {
    staying: list[Crew] = [];
    for crew in self.crews {
        try {
            for data in crew.wire.poll() {
                self.heed(crew, read_message(data), now);
            }
            if not crew.wire.closed and now - crew.heard <= SILENCE {
                staying.append(crew);
                continue;
            }
        } except (OSError, ValueError) {}
        crew.wire.close();
        if crew.race is not None and crew.seat is not None {
            crew.race.leave(crew.seat);
        }
    }
    self.crews = staying;
    self.races = {code: race for (code, race) in self.races.items() if race.crew()};
}

impl Harbormaster.publish(now: float) {
    for crew in self.crews {
        if crew.race is not None and crew.seat is not None {
            try {
                crew.wire.send(write_message(crew.race.standing(crew.seat, now)));
            } except (OSError, ValueError) {
                crew.wire.close();
            }
        }
    }
}

impl host(address: str, port: int) {
    listener = Listener(port, address);
    master = Harbormaster();
    print(f"Listening on {address} {listener.port}", flush=True);
    try {
        published = 0.0;
        while True {
            now = time.monotonic();
            peer = listener.accept();
            while peer is not None {
                master.welcome(peer, now);
                peer = listener.accept();
            }
            master.step(now);
            if now - published >= 0.05 {
                master.publish(now);
                published = now;
            }
            time.sleep(0.004);
        }
    } finally {
        listener.close();
    }
}

impl Fleet.say(message: dict[str, any]) {
    self.wire.send(write_message(message));
}

impl Fleet.board(code: str) {
    self.say({"board": code});
}

impl Fleet.start {
    self.say({"start": True});
}

impl Fleet.close {
    self.wire.close();
}

impl Fleet.update(move: int, now: float) {
    if self.phase in ["Closed", "Finished"] {
        return;
    }
    try {
        for data in self.wire.poll() {
            self.heed(read_message(data), now);
        }
        if self.wire.closed or now - self.heard > SILENCE {
            raise ConnectionError("The race connection was lost.");
        }
        if self.phase != "Closed" and (move != self.move or now - self.spoken > 0.1) {
            self.say({"move": move, "sent": int(now * 1000)});
            self.move = move;
            self.spoken = now;
        }
    } except (OSError, ValueError) as e {
        self.phase = "Closed";
        self.note = str(e);
    }
    if self.phase in ["Closed", "Finished"] {
        self.close();
    }
}

impl Fleet.heed(message: any, now: float) {
    self.heard = now;
    if "echo" in message {
        self.latency = max(0, int(now * 1000) - int(message["echo"]));
        return;
    }
    phase = str(message.get("phase"));
    if phase not in ["Lobby", "Countdown", "Racing", "Finished", "Closed"] {
        raise ConnectionError("expected a race phase");
    }
    if phase == "Closed" {
        self.phase = phase;
        self.note = str(message.get("note", ""));
        return;
    }
    self.lanes = [int(n) for n in message["lanes"]];
    if phase == "Lobby" {
        self.code = str(message["code"]);
        self.lane = int(message["lane"]);
        self.players = len(self.lanes);
    } elif phase == "Countdown" {
        self.tick = int(message["tick"]);
    } else {
        streams: list[any] = message["streams"];
        self.lane = int(message["lane"]);
        if not self.streams {
            self.streams = [[] for one in streams];
        }
        if len(streams) != len(self.streams)
            or int(message["first"]) != len(self.streams[0])
            or not 0 <= self.lane < len(streams)
        {
            raise ConnectionError("the race skipped a tick");
        }
        for (i, moves) in enumerate(streams) {
            for move in moves {
                if not -4 <= int(move) <= 4 {
                    raise ConnectionError("expected a move between -4 and 4");
                }
                self.streams[i].append(int(move));
            }
        }
        self.tick = len(self.streams[0]);
    }
    self.phase = phase;
}

impl Fleet.line(keys: str) -> str {
    if self.phase == "Lobby" {
        first = bool(self.lanes) and self.lane == self.lanes[0];
        ready = "Wait for another boat"
            if self.players < 2
            else (f"{keys} to start" if first else "Wait for the host");
        return f"Room {self.code}   Lane {self.lane + 1}   {self.players}/{SEATS}   "
            f"{ready}";
    }
    if self.phase == "Countdown" {
        return f"Starting in {(59 - self.tick) // 60}";
    }
    if self.phase == "Racing" {
        return f"Lane {self.lane + 1}   {self.latency} ms";
    }
    return self.note or self.phase;
}
