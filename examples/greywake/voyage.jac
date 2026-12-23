"""Steering and navigation at sixty simulation ticks per second."""

obj Checkpoint {
    has tick: int,
        data: any,
        tiles: dict[str, float],
        hits: list[int],
        contacts: list[Contact];
}

obj Voyage(Course) {
    has basin: Basin,
        saves: list[Checkpoint] = [];

    def step(steer: int, motor: int);
    def input(packed: int);
    def record;
    def fork;
    def seek(tick: int, past: list[int]);
    def sync;
}
