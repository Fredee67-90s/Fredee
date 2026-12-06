# Compile check harness

Unity cannot run in the cloud container this project is developed in, so this harness
exists to catch the large class of mistakes that a compiler catches: typos, wrong member
names on our own types, bad signatures, unreachable code, missing usings.

It compiles `Assets/Fredee/**` against hand-written stubs of the Unity API in `Stubs/`
using the plain .NET SDK.

## What it proves

A pass means the project's C# is syntactically valid and internally consistent: our own
classes, interfaces and call sites agree with each other.

## What it does NOT prove

The stubs were written from knowledge of the Unity API, not generated from Unity's real
assemblies. A pass therefore does **not** prove that every Unity API call has the right
signature for your Unity version, and it proves nothing at all about runtime behaviour.
Unity's own compiler in the editor is the authority; this is a fast first filter.

## Running it

```bash
cd tools/compilecheck
./check.sh            # new Input System path
./check.sh legacy     # legacy Input Manager path
```
