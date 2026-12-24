def crewed(boats: int, now: float) -> tuple[Race, list[Seat]] {
    race = Race("test");
    seats: list[Seat] = [];
    for lane in range(boats) {
        seat = race.board(now);
        if seat is not None {
            seats.append(seat);
        }
    }
    return (race, seats);
}

test "only the host can start a race, and not alone" {
    (race, seats) = crewed(1, 10.0);
    assert not race.start(seats[0], 11.0);
    (race, seats) = crewed(2, 10.0);
    assert not race.start(seats[1], 11.0) and race.start(seats[0], 11.0);
    assert race.standing(seats[0], 11.5)["phase"] == "Countdown";
}

test "every boat is given the same inputs" {
    (race, seats) = crewed(2, 10.0);
    race.start(seats[0], 10.0);
    race.steer(seats[0], 3, 13.0);
    race.steer(seats[1], -1, 13.0);
    first = race.standing(seats[0], 13.25);
    second = race.standing(seats[1], 13.25);
    assert first["streams"] == second["streams"] == [[3] * 15, [-1] * 15];
    assert (first["lane"], second["lane"]) == (0, 1);
}

test "a silent boat goes neutral after half a second" {
    (race, seats) = crewed(2, 10.0);
    race.start(seats[0], 10.0);
    race.steer(seats[1], 4, 13.0);
    late = race.standing(seats[0], 13.75);
    assert late["streams"][1] == [4] * 30 + [0] * 15;
}

test "a race takes four boats and none once it has started" {
    (race, seats) = crewed(4, 10.0);
    assert len(seats) == 4 and race.board(10.0) is None;
    (race, seats) = crewed(2, 10.0);
    race.start(seats[0], 10.0);
    assert race.board(11.0) is None;
}

test "a boat that leaves keeps its inputs and is no longer in the fleet" {
    (race, seats) = crewed(2, 10.0);
    race.start(seats[0], 10.0);
    race.steer(seats[1], 3, 13.0);
    race.advance(13.25);
    race.leave(seats[1]);
    live = race.standing(seats[0], 13.5);
    assert live["lanes"] == [0] and live["streams"][1] == [3] * 15 + [0] * 15;
}

test "a slow boat is given the race in pages without missing a tick" {
    (race, seats) = crewed(2, 10.0);
    race.start(seats[0], 10.0);
    first = race.standing(seats[0], 24.0);
    last = race.standing(seats[0], 24.0);
    assert len(first["streams"][0]) == 600 and last["first"] == 600;
    assert len(last["streams"][0]) == 60;
}

test "two boats meet in a room, race and are shown the same moves" {
    listener = Listener();
    master = Harbormaster();
    url = f"ws://127.0.0.1:{listener.port}/";
    now = 100.0;
    host = Fleet(connect(url), now);
    peer = Fleet(connect(url), now);
    host.board("");
    def pass_time(seconds: float) {
        for turn in range(int(seconds * 20)) {
            now += 0.05;
            wire = listener.accept();
            while wire is not None {
                master.welcome(wire, now);
                wire = listener.accept();
            }
            master.step(now);
            master.publish(now);
            host.update(3, now);
            peer.update(1, now);
            time.sleep(0.002);
        }
    }
    pass_time(0.5);
    assert host.phase == "Lobby" and len(host.code) == 6, host.line("Enter");
    peer.board(host.code);
    pass_time(0.5);
    assert host.players == peer.players == 2 and peer.lane == 1, peer.line("Enter");
    peer.start();
    pass_time(0.2);
    assert host.phase == "Lobby";
    host.start();
    pass_time(4.0);
    same = min(host.tick, peer.tick);
    assert host.phase == "Racing" and same > 30, host.line("Enter");
    for lane in range(2) {
        assert host.streams[lane][:same] == peer.streams[lane][:same];
    }
    assert host.streams[0][-1] == 3 and host.streams[1][-1] == 1;
    peer.close();
    pass_time(0.5);
    assert host.lanes == [0];
    host.close();
    listener.close();
}

test "a boat that asks for a race there is not is told so" {
    listener = Listener();
    master = Harbormaster();
    lost = Fleet(connect(f"ws://127.0.0.1:{listener.port}/"), 1.0);
    lost.board("NOWHERE");
    for turn in range(50) {
        wire = listener.accept();
        if wire is not None {
            master.welcome(wire, 1.0);
        }
        master.step(1.0);
        lost.update(0, 1.0);
        time.sleep(0.002);
    }
    assert lost.line("Enter") == "No open race with that code.", lost.line("Enter");
    listener.close();
}
