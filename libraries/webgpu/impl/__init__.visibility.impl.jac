impl WebGPU.visibility_shader -> any {
    module: any = self.device.createShaderModule({
        "label": "Compact visible indices",
        "code": """
struct Draw {
    count: u32,
    instances: u32,
    first: u32,
    base: i32,
    instance: u32,
}
@group(0) @binding(0) var<storage, read> ranges: array<vec2u>;
@group(0) @binding(1) var<storage, read> candidates: array<Draw>;
@group(0) @binding(2) var<storage, read> source: array<u32>;
@group(0) @binding(3) var<storage, read_write> indices: array<u32>;
@group(0) @binding(4) var<storage, read_write> draws: array<Draw>;
var<workgroup> offsets: array<u32, 32>;

@compute @workgroup_size(256)
fn pack(@builtin(workgroup_id) group: vec3u,
        @builtin(num_workgroups) grid: vec3u,
        @builtin(local_invocation_index) lane: u32) {
    let block = group.y * grid.x + group.x;
    if (block >= arrayLength(&ranges)) { return; }
    let bounds = ranges[block];
    let size = bounds.y - bounds.x;
    if (lane < size) {
        let draw = candidates[bounds.x + lane];
        offsets[lane] = select(0u, draw.count, draw.instances != 0u);
    }
    workgroupBarrier();
    let first = candidates[bounds.x].first - candidates[0].first;
    if (lane == 0u) {
        var cursor = first;
        for (var j = 0u; j < size; j++) {
            let count = offsets[j];
            offsets[j] = cursor;
            cursor += count;
        }
        draws[block] = Draw(cursor - first, 1u, first, 0, 0u);
    }
    workgroupBarrier();
    let row = lane / 8u;
    if (row < size) {
        let draw = candidates[bounds.x + row];
        if (draw.instances != 0u) {
            let dst = offsets[row];
            for (var i = lane % 8u; i < draw.count; i += 8u) {
                indices[dst + i] = source[draw.first + i];
            }
        }
    }
}
""",
    });
    return self.device.createComputePipelineAsync({
        "layout": "auto",
        "label": "Compact visible indices",
        "compute": {"module": module, "entryPoint": "pack"},
    });
}

impl WebGPU.prepare_visibility(task: any, blocks: list[int]) -> Compacted {
    count = len(blocks) // 2;
    if count < 1 or task.indices * 4 > self.index.size {
        raise ValueError("Invalid indexed visibility range");
    }
    usage: any = window.GPUBufferUsage;
    def storage(size: int, flags: int) -> any {
        return self.device.createBuffer({"size": size, "usage": usage.STORAGE | flags});
    }
    table: any = storage(8 * count, usage.COPY_DST);
    self.device.queue.writeBuffer(table, 0, new(window.Uint32Array, blocks));
    indices: any = storage(4 * task.indices, usage.INDEX);
    draws: any = storage(20 * count, usage.INDIRECT);
    buffers: list[any] = [
        table,
        self.indirect[task.indirect],
        self.index,
        indices,
        draws,
    ];
    group: any = self.device.createBindGroup({
        "layout": self.compactor.getBindGroupLayout(0),
        "entries": [
            {"binding": k, "resource": {"buffer": buf}}
            for (k, buf) in enumerate(buffers)
        ],
    });
    x = min(count, self.device.limits.maxComputeWorkgroupsPerDimension);
    return Compacted(indices, draws, group, x, (count + x - 1) // x);
}
