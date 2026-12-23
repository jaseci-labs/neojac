impl Flight.focus_rock(settle: bool) {
    rock = self.rocks;
    if rock is not None {
        eye = self.eye();
        rock.update(eye.x / ROCK_SPAN + 0.5, eye.z / ROCK_SPAN + 0.5, settle);
    }
}
