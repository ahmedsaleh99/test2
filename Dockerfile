# syntax=docker/dockerfile:1
FROM nvidia/cuda:12.4.1-devel-ubuntu22.04

SHELL ["/bin/bash", "-o", "pipefail", "-c"]
ENV LANG=C.UTF-8 LC_ALL=C.UTF-8

RUN apt-get update && apt-get install -y --no-install-recommends \
    bash-completion ca-certificates curl bzip2 build-essential git make openssh-client sudo tini \
    && rm -rf /var/lib/apt/lists/*

RUN groupadd --gid 1000 dev \
    && useradd --uid 1000 --gid dev --create-home --shell /bin/bash dev \
    && printf 'dev ALL=(ALL) NOPASSWD:ALL\n' > /etc/sudoers.d/dev \
    && chmod 0440 /etc/sudoers.d/dev

ENV PATH=/home/dev/miniforge3/bin:${PATH}
RUN mkdir -p /home/dev/.codex /home/dev/.bash-history \
    && chown -R dev:dev /home/dev
ARG WORKSPACE_DIR=/app
ENV WORKSPACE_DIR=${WORKSPACE_DIR}
WORKDIR ${WORKSPACE_DIR}

# The dev container bind-mounts these repositories from the host.
RUN git config --system --add safe.directory "${WORKSPACE_DIR}" \
    && git config --system --add safe.directory "${WORKSPACE_DIR}/third_party/*"

USER dev

# Install Miniforge in the development user's home directory.
RUN curl -fsSL "https://github.com/conda-forge/miniforge/releases/latest/download/Miniforge3-Linux-$(uname -m).sh" -o /tmp/miniforge.sh \
    && bash /tmp/miniforge.sh -b \
    && rm /tmp/miniforge.sh \
    && conda init bash

# Conda provides Python; pip installs project dependencies.
RUN conda install --yes --name base python=3.10 pip \
    && conda clean --all --yes

COPY requirements.txt ./
RUN --mount=type=cache,target=/home/dev/.cache/pip,uid=1000,gid=1000 \
    python -m pip install -r requirements.txt

COPY requirements-dev.txt ./
RUN --mount=type=cache,target=/home/dev/.cache/pip,uid=1000,gid=1000 \
    python -m pip install -r requirements-dev.txt

RUN python -c "import torch, torchvision; assert torch.version.cuda == '12.4'"

COPY .devcontainer/bashrc /etc/dldevtemplate-bashrc
RUN printf '\nsource /etc/dldevtemplate-bashrc\n' >> /home/dev/.bashrc

ENTRYPOINT ["tini", "--"]
CMD ["/bin/bash"]
