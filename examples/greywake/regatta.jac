"""Races for up to four boats, whose inputs one server collects, times and gives out."""
import json;
import math;
import secrets;
import sys;
import time;
import from jacgame.channel { Channel, Listener, connect }

glob ROOM_LIMIT: int = 32,
     SEATS: int = 4,
     TICKS: int = 36000,
     SILENCE: float = 10.0,
     CUTOFF: float = 0.5,
     PAGE: int = 600;

obj Seat {
    has lane: int,
        heard: float,
        move: int = 0,
        away: bool = False,
        sent: int = 0,
        inputs: list[int] = [];
}

obj Race {
    has code: str,
        started: float = 0.0,
        seats: list[Seat] = [];
    def board(now: float) -> Seat | None;
    def crew -> list[int];
    def start(seat: Seat, now: float) -> bool;
    def steer(seat: Seat, move: int, now: float);
    def leave(seat: Seat);
    def advance(now: float) -> int;
    def standing(seat: Seat, now: float) -> dict[str, any];
}

obj Crew {
    has wire: Channel,
        heard: float,
        race: Race | None = None,
        seat: Seat | None = None;
}

obj Harbormaster {
    has races: dict[str, Race] = {},
        crews: list[Crew] = [];
    def welcome(wire: Channel, now: float);
    def seat(crew: Crew, code: str, now: float) -> str;
    def heed(crew: Crew, message: any, now: float);
    def step(now: float);
    def publish(now: float);
}

obj Fleet {
    has wire: Channel,
        heard: float,
        phase: str = "Connecting",
        code: str = "",
        lane: int = 0,
        players: int = 0,
        tick: int = 0,
        lanes: list[int] = [],
        streams: list[list[int]] = [],
        note: str = "",
        latency: int = 0,
        spoken: float = 0.0,
        move: int = 0;
    def say(message: dict[str, any]);
    def board(code: str);
    def start;
    def update(move: int, now: float);
    def heed(message: any, now: float);
    def close;
    def line(keys: str) -> str;
}

def host(address: str, port: int);
def read_message(data: bytes) -> any;
def write_message(message: dict[str, any]) -> bytes;
