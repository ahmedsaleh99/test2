"""Run one CUDA training step with the upstream PyTorch MNIST network."""

import runpy
from pathlib import Path

import torch
import torch.nn.functional as F


def main():
    if not torch.cuda.is_available():
        raise RuntimeError("CUDA is unavailable. Run the container with --gpus all.")
    if torch.version.cuda != "12.4":
        raise RuntimeError(f"Expected a CUDA 12.4 PyTorch build, got {torch.version.cuda}.")

    source = (
        Path(__file__).resolve().parents[1]
        / "third_party/pytorch-examples/mnist/main.py"
    )
    network = runpy.run_path(str(source))["Net"]
    torch.manual_seed(0)
    model = network().cuda()
    optimizer = torch.optim.SGD(model.parameters(), lr=0.01)
    inputs = torch.randn(8, 1, 28, 28, device="cuda")
    targets = torch.randint(0, 10, (8,), device="cuda")

    optimizer.zero_grad()
    loss = F.nll_loss(model(inputs), targets)
    if not torch.isfinite(loss).item():
        raise RuntimeError("Training produced a non-finite loss.")
    loss.backward()
    optimizer.step()
    torch.cuda.synchronize()
    print(f"PyTorch {torch.__version__}, CUDA {torch.version.cuda}")
    print(f"GPU: {torch.cuda.get_device_name(0)}")
    print(f"CUDA training step passed. Loss: {loss.item():.4f}")


if __name__ == "__main__":
    main()
