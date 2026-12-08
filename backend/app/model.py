import torch
from torch import nn


def block(a, b):
    return nn.Sequential(nn.Conv2d(a, b, 3, padding=1), nn.ReLU(),
                         nn.Conv2d(b, b, 3, padding=1), nn.ReLU())


class TinyUNet(nn.Module):
    def __init__(self):
        super().__init__()
        self.enc1 = block(3, 16)
        self.enc2 = block(16, 32)
        self.middle = block(32, 64)
        self.dec2 = block(96, 32)
        self.dec1 = block(48, 16)
        self.out = nn.Conv2d(16, 1, 1)

    def forward(self, x):
        a = self.enc1(x)
        b = self.enc2(nn.functional.max_pool2d(a, 2))
        c = self.middle(nn.functional.max_pool2d(b, 2))
        c = nn.functional.interpolate(c, size=b.shape[-2:], mode="bilinear", align_corners=False)
        c = self.dec2(torch.cat([c, b], 1))
        c = nn.functional.interpolate(c, size=a.shape[-2:], mode="bilinear", align_corners=False)
        return self.out(self.dec1(torch.cat([c, a], 1)))
