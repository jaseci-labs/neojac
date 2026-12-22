"""Compile saved or unsaved Jac for Node with console as the only declared global."""
import os;
import sys;

def console_environment(query: JavaScriptRequest) -> JsStubs;

with entry {
    if len(sys.argv) not in [4, 5] {
        raise ValueError("usage: transpile RUNTIME_ROOT MAIN OUTPUT [EDITED_MAIN]");
    }
    host = LocalCompiler(home=sys.argv[1], image=sys.executable);
    host.start();
    workspace = host.workspace();
    workspace.targets.javascript = TargetJavaScript(declarations=console_environment);
    path = os.path.abspath(sys.argv[2]);
    if len(sys.argv) == 5 {
        with open(sys.argv[4]) as f {
            workspace.open(path, f.read(), 1);
        }
    }
    target = JavaScript(out=os.path.abspath(sys.argv[3]));
    result = workspace.compile(
        Asked(main=path, host="node"), target.prepare, target.write
    );
    for diagnostic in result.records {
        print(diagnostic.code, diagnostic.msg);
    }
    if not result.emitted {
        sys.exit(1);
    }
}
