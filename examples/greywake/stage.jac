"""Harbor views, pass counts and inspection data shared by native and browser races."""
import math;

obj Stage(Lens) {
    has models: Models = Models(),
        land: TerrainWindow = TerrainWindow(),
        chosen: str = "light",
        layer: str = "Lit",
        isolated: bool = False,
        items: list[str] = ["sea", "rim"],
        passes: dict[str, tuple[str, str]] = {
            "Sunset": ("impl/seascape.impl.jac", "Shade the sky behind the harbor."),
            "Inlet": (
                "impl/seascape.impl.jac",
                "Displace the water grid and reflect the sunset.",
            ),
            "Islands": (
                "impl/seascape.land.impl.jac",
                "Draw the resident terrain tiles.",
            ),
            "Contours": (
                "impl/seascape.land.impl.jac",
                "Show the terrain mesh and detail boundaries.",
            ),
            "Guides": (
                "impl/seascape.land.impl.jac",
                "Draw collision geometry or selection bounds.",
            ),
            "Harbor": (
                "impl/seascape.models.impl.jac",
                "Transform solid parts and shade their surfaces.",
            ),
            "Edges": (
                "impl/seascape.models.impl.jac",
                "Draw the edges of solid parts.",
            ),
            "Beam": (
                "impl/seascape.models.impl.jac",
                "Blend the rotating beacon into the scene.",
            ),
            "Fleet": (
                "impl/seascape.models.impl.jac",
                "Draw boats in occupied opponent lanes.",
            ),
            "HUD": ("impl/pier.impl.jac", "Draw the course, clock and rivals."),
        };
    def choose(id: str);
    def valid_selection(id: str, isolated: bool) -> bool;
    def overview(
        p: Course, mode: str, recorded: int, pipelines: list[any]
    ) -> dict[str, any];
    def prepare(trip: Course);
    def layers -> dict[str, int];
    def update(trip: Course, aspect: float) -> dict[str, float];
    def bounds -> list[float];
    def outline -> list[float];
    def frame_item;
    def select_at(x: float, y: float);
    def describe -> list[any];
}
