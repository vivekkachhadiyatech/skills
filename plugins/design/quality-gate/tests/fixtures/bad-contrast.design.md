---
name: Bad Contrast Example
colors:
  background: "#FFFFFF"
  text: "#AAAAAA"
components:
  body-text:
    backgroundColor: "#FFFFFF"
    textColor: "#AAAAAA"
---

## Overview

Minimal fixture with a foreground/background pair that fails WCAG AA contrast.

## Colors

- **background (#FFFFFF):** White canvas.
- **text (#AAAAAA):** Light grey — approximately 1.6:1 contrast on white, fails WCAG AA (4.5:1 minimum).

## Components

The body-text component uses #AAAAAA on #FFFFFF, which fails the WCAG AA contrast requirement.
