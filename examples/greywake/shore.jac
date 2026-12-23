"""WebGPU presentation and live rigid body poses for the harbor race."""
import from jacgame.webgpu { WebGPU }

obj Harbor(Stage) {
    has trip: Voyage,
        renderer: WebGPU;
    async def open;
    def place(part: Part, body: any);
    def draw;
    def valid_pose(p: any) -> bool;
    def restore(p: any);
}
