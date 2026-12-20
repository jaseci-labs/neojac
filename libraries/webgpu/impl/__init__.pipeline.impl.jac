impl WebGPU.pipeline(task: any, index: int) {
    device: any = self.device;
    compute = task.groups > 0;
    layout: dict[str, any] = {"label": task.name, "layout": "auto"};
    entries: dict[int, any] = {};
    uniforms: any = device.createBuffer({
        "size": 128,
        "usage": window.GPUBufferUsage.UNIFORM | window.GPUBufferUsage.COPY_DST,
    });
    self.uniform.append(uniforms);
    params: any = new(window.Float32Array, 32);
    count: any = new(window.Uint32Array, params.buffer);
    count[0] = task.count;
    self.params.append(params);
    if compute or task.uniforms.length {
        entries[12] = {"buffer": uniforms};
    }
    for stage in task.stages {
        label = f"{task.name} ({stage.kind})";
        module: any = device.createShaderModule({"label": label, "code": stage.code});
        compiled: any = await module.getCompilationInfo();
        for issue in compiled.messages {
            if issue.type == "error" {
                raise ValueError(
                    f"{label} {issue.lineNum}:{issue.linePos} {issue.message}"
                );
            }
        }
        layout[stage.kind] = {"module": module, "entryPoint": "main"};
        for b in stage.bindings {
            n: int = b.slot;
            if n in entries {
                continue;
            }
            if b.role == "storage" and (b.reads or b.writes) {
                entries[n] = {"buffer": self.resources[n]};
            } elif b.role == "bounds" {
                entries[n] = {
                    "buffer": self.buffer(task.bounds, window.GPUBufferUsage.STORAGE),
                };
            } elif b.role == "visibility" {
                self.indirect[index] = self.buffer(
                    task.draws,
                    window.GPUBufferUsage.STORAGE | window.GPUBufferUsage.INDIRECT,
                );
                entries[n] = {"buffer": self.indirect[index]};
            } elif b.role == "texture" {
                for slot in range(n, n + (2 if b.pages else 1)) {
                    entries[slot] = self.views[slot];
                    entries[slot + 13] = self.filters[slot];
                }
            }
        }
    }
    pipeline: any = None;
    if compute {
        if task.groups > device.limits.maxComputeWorkgroupsPerDimension {
            raise ValueError(f"{task.name} exceeds the adapter dispatch limit");
        }
        pipeline = await device.createComputePipelineAsync(layout);
    } else {
        targets: list[any] = [];
        for target in self.plan.targets {
            if target.name != task.target {
                continue;
            }
            for fmt in target.formats {
                color: dict[str, any] = {
                    "format": "rgba16float" if fmt == "rgba16f" else "rgba8unorm",
                };
                if task.blend != "opaque" {
                    color["blend"] = {
                        "color": {
                            "srcFactor": "src-alpha",
                            "dstFactor": "one"
                                if task.blend == "add"
                                else "one-minus-src-alpha",
                        },
                        "alpha": {
                            "srcFactor": "one",
                            "dstFactor": "one-minus-src-alpha",
                        },
                    };
                }
                targets.append(color);
            }
            if target.depth {
                layout["depthStencil"] = {
                    "format": "depth32float",
                    "depthWriteEnabled": task.depth == "write",
                    "depthCompare": "always" if task.depth == "off" else "less-equal",
                };
            }
        }
        layout["fragment"]["targets"] = targets;
        layout["primitive"] = {
            "topology": "triangle-list"
                if task.topology == "triangles"
                else "point-list",
        };
        pipeline = await device.createRenderPipelineAsync(layout);
        if task.topology == "triangles" {
            self.triangles += (task.indices or task.count) // 3;
        }
    }
    self.pipelines.append(pipeline);
    self.groups.append(
        device.createBindGroup({
            "layout": pipeline.getBindGroupLayout(0),
            "entries": [
                {"binding": slot, "resource": resource}
                for (slot, resource) in entries.items()
            ],
        })
            if entries
            else None,
    );
}

impl WebGPU.frame(values: dict[str, float], hidden: set[str] | None = None) {
    if self.error {
        raise RuntimeError(self.error);
    }
    encoder: any = self.device.createCommandEncoder();
    render: any = None;
    current = "";
    self.draws = 0;
    timed = self.timestamps is not None and not self.busy;
    labels: list[str] = [];
    for (k, task) in enumerate(self.plan.passes) {
        params: any = self.params[k];
        for port in task.uniforms {
            params[port.slot] = values[port.name];
        }
        if task.groups or task.uniforms.length {
            self.device.queue.writeBuffer(self.uniform[k], 0, params);
        }
        if task.groups {
            compute: dict[str, any] = {"label": task.name};
            if timed {
                slot = len(labels) * 2;
                labels.append(task.name);
                compute["timestampWrites"] = {
                    "querySet": self.timestamps,
                    "beginningOfPassWriteIndex": slot,
                    "endOfPassWriteIndex": slot + 1,
                };
            }
            work: any = encoder.beginComputePass(compute);
            work.setPipeline(self.pipelines[k]);
            work.setBindGroup(0, self.groups[k]);
            work.dispatchWorkgroups(task.groups);
            work.end();
        } else {
            if current != task.target {
                if render {
                    render.end();
                }
                current = task.target;
                desc: dict[str, any] = self.targets[current].copy();
                if timed {
                    pos = len(labels) * 2;
                    labels.append(current);
                    desc["timestampWrites"] = {
                        "querySet": self.timestamps,
                        "beginningOfPassWriteIndex": pos,
                        "endOfPassWriteIndex": pos + 1,
                    };
                }
                if current == "display" {
                    desc["colorAttachments"][0]["view"] = self.context.getCurrentTexture().createView();
                }
                render = encoder.beginRenderPass(desc);
            }
            render.setPipeline(self.pipelines[k]);
            if self.groups[k] {
                render.setBindGroup(0, self.groups[k]);
            }
            if task.indices {
                render.setIndexBuffer(self.index, "uint32");
                if task.indirect >= 0 {
                    first = 0;
                    commands: any = self.indirect[task.indirect];
                    if hidden {
                        for section in task.sections {
                            if section.name in hidden {
                                for j in range(first, section.first) {
                                    render.drawIndexedIndirect(commands, 20 * j);
                                }
                                self.draws += section.first - first;
                                first = section.end;
                            }
                        }
                    }
                    stop: int = self.plan.passes[task.indirect].count;
                    for j in range(first, stop) {
                        render.drawIndexedIndirect(commands, 20 * j);
                    }
                    self.draws += stop - first;
                } else {
                    render.drawIndexed(task.indices, 1, task.first);
                    self.draws += 1;
                }
            } else {
                render.draw(task.count);
                self.draws += 1;
            }
        }
    }
    render.end();
    if timed {
        encoder.resolveQuerySet(self.timestamps, 0, 2 * len(labels), self.resolve, 0);
        encoder.copyBufferToBuffer(self.resolve, 0, self.reader, 0, 16 * len(labels));
    }
    self.device.queue.submit([encoder.finish()]);
    if timed {
        self.measure(labels);
    }
}
