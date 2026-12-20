"""Connect a running browser game to its parent's Game Studio inspector."""

obj GameView {
    has browser: any,
        origin: str,
        describe: any = None,
        command: any = None,
        listening: bool = False,
        failure: str = "",
        host: str = "",
        channel: str = "",
        serial: int = 0;

    def listen(describe: any, command: any);
    def fail(message: str);
    def attach;
    def receive(e: any);
    def publish(request: int = 0);
}
