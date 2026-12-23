impl Harbor.valid_pose(p: any) -> bool {
    if not p {
        return False;
    }
    center: any = getattr(p, "center", None);
    return getattr(p, "mode", None) in ["Orbit", "Player", "Map", "Fly", "Dolly"]
        and Array.isArray(center)
        and center.length == 3
        and all([window.Number.isFinite(v) for v in center])
        and all([
            window.Number.isFinite(getattr(p, key, None))
            for key in ["distance", "pitch", "azimuth"]
        ]);
}

impl Harbor.restore(p: any) {
    if self.valid_pose(p) {
        self.aim.move(p.center[0], p.center[1], p.center[2]);
        self.radius = Math.max(2, Math.min(180, p["distance"]));
        self.pitch = p["pitch"];
        self.azimuth = p["azimuth"];
        self.view = p["mode"];
    }
}
