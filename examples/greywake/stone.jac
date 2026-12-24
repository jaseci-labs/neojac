"""Produce the repeating headland texture with one filtering gutter per tile."""
import from jacgame.streaming { PageGrid }

glob ROCK_GRID: PageGrid = PageGrid(128, 64, 101),
     ROCK_SPAN: float = 256.0;
def stone_hash(x: int, y: int, mask: int) -> int;
def stone_tile(level: int, x: int, y: int) -> bytes;
