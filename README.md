# HIPIFY

HIPIFY is a set of tools that you can use to automatically translate CUDA source code into portable
[HIP](https://github.com/ROCm/HIP) C++.

## Documentation

The published documentation is available at [HIPIFY](https://rocm.docs.amd.com/projects/HIPIFY/en/latest/index.html) in an organized, easy-to-read format, with search and a table of contents. The documentation source files reside in the `HIPIFY/docs` folder of this GitHub repository. As with all ROCm projects, the documentation is open source. For more information on contributing to the documentation, see [Contribute to ROCm documentation](https://rocm.docs.amd.com/en/latest/contribute/contributing.html).

To build our documentation locally, run the following code.

```bash
cd docs

pip3 install -r .sphinx/requirements.txt

python3 -m sphinx -T -E -b html -d _build/doctrees -D language=en . _build/html
```

To build `CUDA2HIP` (CUDA APIs supported by HIP) documentation, run the following `hipify-clang`
command. This builds the same content as
[Supported CUDA APIs](./docs/reference/supported_apis.md#supported-cuda-apis).

```bash
hipify-clang --md --doc-format=full --doc-roc=joint

# Alternatively, you can use:

hipify-clang --md --doc-format=full --doc-roc=separate
```

To generate this documentation in CSV, use the `--csv` option instead of `--md`. Instead of using
the `full` format, you can also build in `strict` or `compact` format.

To see all available options, use the `--help` or `--help-hidden` `hipify-clang` option.

## Docker

This repository includes a `Dockerfile` that builds a `hipify-clang` container image based on:

- `nvidia/cuda:11.8.0-cudnn8-devel-ubuntu22.04`

The image builds a matching `LLVM+Clang` toolchain from source (default: `llvmorg-15.0.7`) and then
builds and installs `hipify-clang`.

### Build the image

From the repository root:

```bash
docker build -t hipify-clang:cuda11.8 .
```

Optionally override the LLVM/Clang tag:

```bash
docker build --build-arg LLVM_TAG=llvmorg-15.0.7 -t hipify-clang:cuda11.8 .
```

### Convert code from a specified path (mount a host folder)

`hipify-clang` needs the same headers/defines used during compilation. The simplest workflow is:

1. Mount your project into the container.
2. Run `hipify-clang` on a specific file path (or multiple file paths).

#### Convert a single file (in-place)

```bash
docker run --rm \
	-v "$(pwd)":/work \
	-w /work \
	hipify-clang:cuda11.8 \
	hipify-clang path/to/file.cu \
		--cuda-path=/usr/local/cuda \
		--inplace
```

Notes:

- Add include paths with `-I` and macros with `-D` as needed.
- By default an in-place conversion creates a backup; add `--no-backup` to disable.

#### Convert a file using `compile_commands.json`

If your project exports a compilation database (CMake: `-DCMAKE_EXPORT_COMPILE_COMMANDS=ON`), mount
both the source and the build folder and point `-p` at the build folder:

```bash
docker run --rm \
	-v "$(pwd)":/work \
	-w /work \
	hipify-clang:cuda11.8 \
	hipify-clang -p build path/to/file.cu --cuda-path=/usr/local/cuda --inplace
```

#### Convert many files under a directory

Example (convert all `*.cu` under `src/` in-place):

```bash
docker run --rm \
	-v "$(pwd)":/work \
	-w /work \
	hipify-clang:cuda11.8 \
	bash -lc 'find src -type f -name "*.cu" -print0 | xargs -0 -n 1 hipify-clang --cuda-path=/usr/local/cuda --inplace'
```

### Push the image to Docker Hub

You need a Docker Hub account and an existing repository (for example, `yourname/hipify-clang`).

```bash
docker login

docker tag hipify-clang:cuda11.8 yourname/hipify-clang:cuda11.8
docker push yourname/hipify-clang:cuda11.8

# Optional: also push a "latest" tag
docker tag hipify-clang:cuda11.8 yourname/hipify-clang:latest
docker push yourname/hipify-clang:latest
```
