impl Art.background {
    self.sky.rect(0.0, 0.0, 640.0, 360.0, 0x10112aff);
    for i in range(64) {
        self.sky.rect(
            float(i * 83 % 640), float(i * i * 17 % 360), 2.0, 2.0, 0x838aceaa
        );
    }
}

impl Art.star(x: float, y: float) {
    self.sky.circle(x, y, 17.0, 0xffbf3822);
    self.sky.circle(x, y, 9.0, 0xffd761ff);
}

impl Art.paddle(x: float) {
    self.sky.rect(x - 44.0, 324.0, 88.0, 8.0, 0x59fce2ff);
}

impl Art.label(text: str, x: float) {
    self.font.draw(self.sky, text, x, 16.0, 0xffffffff, 2.0);
}
