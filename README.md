# DLDevTemplate

A template to reduce dependency setup hassle when experimenting with open-source deep learning repositories, using isolated environments that are easier to reproduce.

## Why this template?

You have an experiment idea that combines several open-source models from different repositories. Each brings its own dependencies, installation assumptions, and CUDA/PyTorch requirements. Before you can test the idea, hours go into making them work together. The next experiment brings another set of repositories, and the same setup work starts again.

For example, [VisualSync](https://github.com/stevenlsw/visualsync/blob/main/README.md) brings together models such as SAM2, DEVA, VGGT, CoTracker3, and MASt3R for segmentation, camera pose estimation, tracking, and cross-view correspondence. Its installation instructions specify a setup tested with CUDA 12.4. This is the kind of multi-model research workflow this template aims to support; it does not yet provide a tested VisualSync environment.

DLDevTemplate gives that work a home. Create a repository from this template, add the models as Git submodules, and define their dependencies and setup steps in your own repository. Resolve conflicts manually when needed, then capture the working setup in the Dockerfile and requirements files. The goal is to make future setup a single Docker command after cloning the repository, instead of repeating hours of troubleshooting.

There is no silver bullet for dependency conflicts. Complex integrations may still require changes to installation scripts or upstream code. This template helps reduce the hassle and preserve the fixes so you and others can reuse them.

DLDevTemplate is designed to give each research project its own environment:

- **Git submodules** pin the upstream model repository to a specific commit.
- **Docker dev containers** provide a clean workspace with the CUDA development toolkit needed to build model extensions.
- **Conda** manages Python and dependencies in each container’s base environment, with pip available for packages required by the upstream repositories.

Separate project environments keep dependency changes contained; compatibility within each project still needs to be checked. The container also relies on a compatible host NVIDIA driver and GPU.

## Intended workflow

1. Create a new repository from this template for your experiment idea.
2. Add the open-source model repositories you want to combine as Git submodules.
3. Define their dependencies in your repository’s requirements files and Dockerfile, and choose a suitable CUDA development image.
4. Resolve dependency conflicts manually and make any necessary code adjustments. Commit fixes in your own repository or a fork of the affected submodule.
5. Capture the working setup in Docker and verify that it rebuilds cleanly, so future users can clone the repository with its submodules and launch the experiment environment with one command.

## Adding and removing submodules

Run these commands from the repository root. Submodules live under `third_party/`; the parent repository records the exact commit used by each one.

### Add a repository

Replace the URL and `model-name` with the upstream repository and your chosen directory name:

```bash
git submodule add https://github.com/OWNER/REPOSITORY.git third_party/model-name
git submodule update --init --recursive third_party/model-name
git add .gitmodules third_party/model-name
git commit -m "Add model-name submodule"
```

Add the model's dependencies and installation steps to the requirements files and Dockerfile as needed, then rebuild the Dev Container. Adding a submodule downloads its source; it does not install its dependencies.

After cloning the parent repository, initialize all pinned submodules with:

```bash
git submodule update --init --recursive
```

### Remove a repository

Commit or back up any local work inside the submodule first. Replace `model-name` with the directory to remove:

```bash
git submodule deinit -- third_party/model-name
git rm -- third_party/model-name
git add .gitmodules
git commit -m "Remove model-name submodule"
```

These commands remove the checkout and its entry in `.gitmodules`. Git retains the local submodule history under `.git/modules/`; leaving it there is safe. Remove imports, scripts, and dependencies that relied on the removed repository as well. Removing the bundled `third_party/pytorch-examples` submodule also requires updating or removing `examples/toy_cuda.py`, which imports its MNIST model.

## Current status

The template includes a CUDA 12.4.1 development image, a VS Code Dev Container configuration, Miniforge in its default location, and the official PyTorch examples pinned as a Git submodule. PyTorch 2.6.0 and torchvision 0.21.0 use CUDA 12.4 wheels to match the toolkit. The toy example runs a training step with the upstream MNIST network.

## Open in a Dev Container

With Git, Docker, and the [VS Code Dev Containers extension](https://code.visualstudio.com/docs/devcontainers/containers) installed, open the cloned repository in VS Code and run **Dev Containers: Reopen in Container**. The configuration initializes submodules before building the Dockerfile, enables GPU access, and mounts your repository at `/workspaces/<repository-folder-name>` so edits persist on the host.

The host needs a supported NVIDIA GPU, compatible driver, and NVIDIA Container Toolkit configured for Docker. Inside the container, Bash and the base Conda Python interpreter are selected by default. Run the toy example in its terminal:

```bash
python examples/toy_cuda.py
```

To check prerequisites separately, run `bash scripts/check_host.sh` on the host. It checks installed tools, Docker access, NVIDIA runtime registration, and driver access to the GPU. It does not install anything or verify the VS Code extension.

VS Code Dev Containers automatically copies your host Git configuration and reuses its HTTPS credential helper. Configure your Git name, email, and HTTPS authentication on the host before opening the container; no credential files need to be mounted.

For Git over SSH through VS Code Remote SSH, this project uses the key stored on the remote Linux host. Run this in a terminal on that host before opening the container:

```bash
bash scripts/prepare_ssh_agent.sh
```

The script starts a dedicated agent at `~/.ssh/dldevtemplate-agent/agent.sock` and loads `~/.ssh/id_ed25519`. For another key, run `DLDEV_SSH_KEY=/path/to/key bash scripts/prepare_ssh_agent.sh`. Enter its passphrase on the host if prompted. Initialization also runs this script; prepare passphrase-protected keys beforehand to avoid an interactive prompt during startup.

Run **Dev Containers: Rebuild Container** to apply the mount. Only the agent socket directory is mounted; private keys stay on the host. Inside the container, run `ssh-add -l` and `git ls-remote origin` to verify access using your SSH remote URL. Prepare the host agent again after a host reboot. This explicit mount selects the remote host agent instead of a key forwarded from your local computer. See the [VS Code guide to sharing Git credentials](https://code.visualstudio.com/remote/advancedcontainers/sharing-git-credentials).

After changing dependency files or the Dockerfile, run **Dev Containers: Rebuild Container**.

In the devcontainer terminal, press Tab for Bash completion and use the Up Arrow or Ctrl+R to recall commands. Bash saves commands to a dedicated Docker volume whenever the prompt returns, so history survives rebuilds.

The container runs as `dev`. On Linux (including Remote SSH), Dev Containers updates this user's UID and GID to match the host account, so files and submodules created under `WORKSPACE_DIR` belong to your host user. The username can differ; numeric UID/GID determine file ownership. Miniforge is installed at `/home/dev/miniforge3`, and `sudo` is available for system package installation.

After upgrading from the root-based container, repair existing ownership **on the host, from the affected repository root**, before running **Dev Containers: Rebuild Container**:

```bash
sudo chown -R "$(id -u):$(id -g)" .git third_party
```

This repairs Git metadata and submodule checkouts left by the old container. Repair any other root-owned project files you need to edit as well. Host-side submodule initialization runs before the new container starts, so rebuilding alone cannot repair this existing error. Compare `id -u` and `id -g` on the host and inside the rebuilt container to verify they match.

Codex state and Bash history keep their existing Docker volume names and are mounted at `/home/dev/.codex` and `/home/dev/.bash-history`. A startup command gives the development user ownership of these volumes, preserving existing data across the user change and future rebuilds. Do not delete the volumes if you want to keep that history.

## Existing commands

Dependencies are installed into Conda’s base environment by the Dockerfile. Make provides development and Docker commands only; commands assume Bash.

```bash
make format        # Format and lint
make tests         # Run tests
```

If Conda reports `ruff: command not found`, install the development tools into the base environment used by Make:

```bash
conda run -n base python -m pip install -r requirements-dev.txt
make tests
```

See [Dockerfile](Dockerfile), [requirements.txt](requirements.txt), and [Makefile](Makefile) for the current setup.

## Toy CUDA example

After cloning this repository, check the host, initialize its pinned submodules, and build the image. This requires Bash, Git, and a running Docker daemon; Conda is installed inside the image.

```bash
bash scripts/check_host.sh
git submodule update --init --recursive
docker build -t dldevtemplate .
docker run --rm --gpus all -v "$PWD:/app" dldevtemplate python /app/examples/toy_cuda.py
```

The example imports the MNIST network from the PyTorch submodule and performs a forward pass, backward pass, and optimizer step on synthetic data using CUDA. It needs no dataset download and fails explicitly if CUDA is unavailable. Building requires no GPU; running requires an NVIDIA GPU supported by the selected PyTorch build, a compatible host driver, and NVIDIA Container Toolkit configured for Docker.


The Dev Container automatically uses `/workspaces/${localWorkspaceFolderBasename}` for its Docker build working directory, Git safe-directory paths, bind-mount target, and VS Code workspace folder. For this repository, that is `/workspaces/DLDevTemplate`; no host environment variable is needed. Rebuild the container to apply this change.

Standalone Docker builds default to `/app`, as shown above. To choose another path, pass `--build-arg WORKSPACE_DIR=/workspace` when building and use `/workspace` for the bind-mount target and script path when running.

To open an interactive Bash session:

```bash
docker run --rm -it --gpus all -v "$PWD:/app" dldevtemplate
```
