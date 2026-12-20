impl WebGPU.open(data: any) {
    if self.plan is not None {
        raise RuntimeError("Create a new player for each frame plan");
    }
    try {
        await self.prepare(data);
    } except Exception as error {
        self.close();
        raise error;
    } finally {
        self.chunks = [];
    }
}

impl WebGPU.prepare(data: any) {
    api: any = getattr(window.navigator, "gpu", None);
    if not api {
        raise RuntimeError(
            "WebGPU requires a supported browser on HTTPS or localhost."
        );
    }
    self.adapter = await api.requestAdapter();
    if not self.adapter {
        raise RuntimeError(
            "No WebGPU adapter. Enable hardware acceleration and restart the browser."
        );
    }
    reader: any = new(window.DataView, data);
    if reader.byteLength < 8 or reader.getUint32(0) != 0x4e4a5733 {
        raise ValueError("Expected an NJW3 frame plan");
    }
    length: int = reader.getUint32(4, True);
    offset = 8 + length;
    if offset > data.byteLength or length % 4 {
        raise ValueError("Invalid frame plan length");
    }
    decoder: any = new(window.TextDecoder, "utf-8", {"fatal": True});
    self.plan = window.JSON.parse(
        decoder.decode(new(window.Uint8Array, data, 8, length))
    );
    for size in self.plan.sizes {
        if not window.Number.isSafeInteger(size)
            or size < 0
            or size % 4
            or offset + size > data.byteLength
        {
            raise ValueError("Invalid frame payload length");
        }
        self.chunks.append(new(window.Uint8Array, data, offset, size));
        offset += size;
    }
    if offset != data.byteLength {
        raise ValueError("Unexpected bytes after the frame plan");
    }
    timed: bool = self.adapter.features.has("timestamp-query");
    self.device = await self.adapter.requestDevice({
        "requiredFeatures": ["timestamp-query"] if timed else [],
    });
    if timed {
        count = self.plan.passes.length * 2;
        self.timestamps = self.device.createQuerySet({
            "type": "timestamp",
            "count": count,
        });
        self.resolve = self.device.createBuffer({
            "size": count * 8,
            "usage": window.GPUBufferUsage.QUERY_RESOLVE
                | window.GPUBufferUsage.COPY_SRC,
        });
        self.reader = self.device.createBuffer({
            "size": count * 8,
            "usage": window.GPUBufferUsage.MAP_READ | window.GPUBufferUsage.COPY_DST,
        });
    }
    self.device.lost.then(
        lambda (event: any) {
            if event.reason != "destroyed" {
                self.error = f"WebGPU device lost. Reopen the game. {event.message}";
            }
        },
    );
    self.device.addEventListener(
        "uncapturederror", lambda (event: any) { self.error = event.error.message; }
    );
    self.context = self.canvas.getContext("webgpu");
    self.device.pushErrorScope("validation");
    try {
        self.context.configure({
            "device": self.device,
            "format": "rgba8unorm",
            "usage": window.GPUTextureUsage.RENDER_ATTACHMENT
                | window.GPUTextureUsage.COPY_SRC,
        });
        for stream in self.plan.buffers {
            self.resources[stream.slot] = self.buffer(
                stream.data,
                window.GPUBufferUsage.STORAGE | window.GPUBufferUsage.COPY_SRC,
            );
        }
        if self.chunks[self.plan.indices].byteLength {
            self.index = self.buffer(self.plan.indices, window.GPUBufferUsage.INDEX);
        }
        self.images();
        for spec in self.plan.targets {
            self.target(spec);
        }
        for (k, task) in enumerate(self.plan.passes) {
            await self.pipeline(task, k);
        }
    } finally {
        error: any = await self.device.popErrorScope();
        if error {
            raise ValueError(error.message);
        }
    }
}
