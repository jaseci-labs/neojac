"""The islands, beacon and shipping channel for play and inspection."""
import math;

obj Harbor {
    has trip: Voyage,
        api: any,
        renderer: any = None,
        scene: any = None,
        camera: any = None,
        chosen: str = "light",
        items: any = None,
        lens: any = None,
        water: any = None,
        outline: any = None,
        beam: any = None,
        sail: any = None,
        aim: any = None,
        radius: float = 38.0,
        azimuth: float = -0.12,
        pitch: float = 0.12,
        view: str = "Orbit",
        layer: str = "Lit",
        ticks: int = 0,
        isolated: bool = False;

    def open;
    def group(
        id: str,
        title: str,
        category: str,
        region: str,
        x: float,
        y: float,
        z: float,
        behavior: str,
    ) -> any;
    def solid(
        parent: any, geometry: any, color: str, x: float, y: float, z: float
    ) -> any;
    def sky;
    def hills;
    def tower;
    def route;
    def boat;
    def ocean;
    def select_at(x: float, y: float);
    def bounds -> any;
    def frame_item;
    def home;
    def draw;
    def describe -> list[any];
    def layers;
    def pose -> any;
    def restore(p: any);
}
