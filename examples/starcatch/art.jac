"""Draw the sky, star, paddle and scoreboard on every target."""
import from jacgame.canvas { Canvas }
import from jacgame.draw { Layer }
import from jacgame.font { BitmapFont, pixel_font }

obj Art {
    has sky: Canvas = Canvas(640, 360),
        font: BitmapFont = pixel_font(),
        layer: Layer = Layer(capacity=1024);
    def background;
    def star(x: float, y: float);
    def paddle(x: float);
    def label(text: str, x: float);
}
