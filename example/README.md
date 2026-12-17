# Precision Dial Examples

The following demonstration applications illustrate the capabilities of the `precision_dial` widget.

| Example | Description |
| --- | --- |
| [Generic](generic/) | Interactive showcase of rotary divisions, haptic feedback, themes, custom rendering, and detent events. |
| [Grad-based](grad_based/) | Decimal instrument configuration demonstrating integer conversion between detents, millimeters, and gradians. |
| [Acceleration](acceleration/) | Adjustable velocity thresholds, multiplier, smoothing, hard stops, and haptic cadence. |

## Running the examples

From the repository root:

```bash
make run-generic
make run-grad_based
make run-acceleration
```

The Makefile generates missing Android platform runners automatically.
