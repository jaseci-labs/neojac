test "The first star reaches the paddle on tick 105" {
    game = Drop();
    assert not game.advance(0.5, 104);
    assert game.advance(0.5, 1) and game.score == 1 and game.x == 127;
}

test "A miss resets the streak and the next drop speed" {
    game = Drop();
    game.advance(0.5, 105);
    assert not game.advance(0.5, 78);
    assert game.advance(0.5, 1) and game.score == 0;
    game.advance(0.5, 1);
    assert game.y == 3;
}

test "The paddle stays on screen even between simulation ticks" {
    game = Drop();
    game.advance(-0.1, 0);
    assert game.paddle == 44.0;
    game.advance(1.1, 0);
    assert game.paddle == 596.0;
}
