"""Advance the falling star and paddle at fixed ticks for both players."""

obj Drop {
    has x: int = 320,
        y: int = 0,
        score: int = 0,
        paddle: float = 320.0;
    def advance(mouse: float, ticks: int) -> bool;
}
