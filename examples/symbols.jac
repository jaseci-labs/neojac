"""Find declarations in a Jac program and inspect an optional unsaved edit."""
import os;
import sys;

with entry {
    if len(sys.argv) not in [4, 5] {
        raise ValueError("usage: symbols RUNTIME_ROOT MAIN QUERY [EDITED_MAIN]");
    }
    host = LocalCompiler(home=sys.argv[1], image=sys.executable);
    host.start();
    workspace = host.workspace();
    path = os.path.abspath(sys.argv[2]);
    for version in range(len(sys.argv) - 3) {
        with open(path if version == 0 else sys.argv[4]) as f {
            text = f.read();
        }
        workspace.open(path, text, version + 1);
        snapshot = workspace.analyze(path);
        found = snapshot.symbols(sys.argv[3]);
        for item in found.functions {
            print(version + 1, item.name);
        }
        for record in workspace.diagnostics(path) {
            print(version + 1, record.code, record.msg);
        }
    }
    workspace.close(path);
}
