impl Drop.advance(mouse: float, ticks: int) -> bool {
    self.paddle = max(44.0, min(596.0, mouse * 640.0));
    landed = False;
    for tick in range(ticks) {
        self.y += 3 + min(6, self.score);
        if self.y >= 315 {
            landed = True;
            self.score = self.score + 1 if abs(self.x - self.paddle) <= 44.0 else 0;
            (self.x, self.y) = (24 + (self.x * 37 + 103) % 592, 0);
        }
    }
    return landed;
}
