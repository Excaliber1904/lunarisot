# Upstream report: an absolute HTML part with an auto size gets its left and top twice (for the owner to post)

Written 2026-10-15 by chat D (`deploy/playtest-fixes/D-CLIENT-CIPSOFT-LOOK.md` part D3; finding (3) of the tracker's
Phase 4 row "Findings (B: Helper and Reward Wall)", met by playtest chat B while it rebuilt the Reward Wall).
**Not posted:** the owner posts it if they want to (GitHub, an issue on https://github.com/opentibiabr/otclient/issues,
from the owner's account, like #1841-#1844; memory `upstream-github-posting`).
Checked against OTClient `main` on 2026-10-15: `UIAnchorLayout::updateWidget` (`src/framework/ui/uianchorlayout.cpp`)
still adds `getPositions().left.value` and `.top.value` on top of the margin, and `UIWidget::updateSize`
(`src/framework/ui/uiwidgethtml.cpp`) still writes them into the margin. **Measured** in the 4.1 release's code (our
exe; the same lines) with a probe module: the numbers below. Not fixed in our exe: none of our windows needs it (the
Reward Wall places its parts with box layouts instead; D65: C++ only where a window needs it).

**Correction (2026-10-15, chat D, later that day, part D2):** the table below says a fixed size is placed right, and in
this repro it is. In the Exaltation Forge window an absolute part with a fixed size was placed at twice its offset too:
the dither over a grey box (81 x 64, `left: 1px; top: 1px`, inside a `position: relative` box) drew at 2,2 (measured
on the probe's pictures; it now sits at 0,0 with a 1 px padding, `fixes/forge-window2-look.diff`). What differs from
this repro is not isolated: before posting, rerun the probe with that case (its parent the Conversion page's 83 x 66
grey box: a border image, `position: relative`, an item before the dither) and widen the title and the "Bug" line if it doubles there too.

Everything below the line is the text to paste. Title:

> HTML: position absolute with width or height auto applies left/top twice (margin + offset)

---

**Bug**

A `position: absolute` element whose width or height is `auto` is placed at twice its positive `left` and `top`.

Repro (a module with this HTML and CSS, then read the rects):

```html
<window class="pw">
  <div id="boxA" class="box"><div id="absA" class="abs"></div></div>
  <div id="boxT" class="box"><div id="absT" class="abs auto">Words</div></div>
</window>
```

```css
.pw { position: relative; width: 300px; height: 400px; display: block; }
.box { position: relative; width: 200px; height: 80px; display: block; }
.abs { position: absolute; left: 10px; top: 7px; width: 20px; height: 20px; }
.auto { width: auto; height: auto; }
```

| element | expected (from its box) | got | margin after layout |
|---|---|---|---|
| `absA` (fixed size) | 10, 7 | 10, 7 | 0, 0 |
| `absT` (auto size) | 10, 7 | **20, 14** | 10, 7 |

**Cause**

For an absolute element, `UIWidget::updateSize` (`uiwidgethtml.cpp`, the `if (m_positionType == PositionType::Absolute)`
block) resolves `left`/`top` and stores them as the element's margins:

```cpp
} else if (hasL) {
    setMarginLeft(std::max(0, (left == INT_MIN ? 0 : left)));
...
// the same for top
```

`UIAnchorLayout::updateWidget` then starts from that margin and adds the offset again:

```cpp
case Fw::AnchorLeft: {
    auto margin = widget->getMarginLeft();          // already holds `left`
    ...
    if (widget->getPositionType() == PositionType::Relative || widget->getPositionType() == PositionType::Absolute) {
        if (widget->getPositions().left.unit != Unit::Auto)
            margin -= hookedWidget->getPaddingLeft();
        margin += widget->getPositions().left.value;    // added a second time
    }
```

(the same in `case Fw::AnchorTop` with `top`). Negative offsets are clamped to 0 in the margin (`std::max(0, ...)`), so
only positive ones double; `right`/`bottom` go the same way. In our measurement the margin is written on the auto-size
path; a fixed-size element kept margin 0 and was placed right.

**Fix (suggested)**

Use one of the two, not both: either `updateSize` stops writing the resolved offsets into the margins for absolute
elements (the anchor layout already adds them), or `updateWidget` adds `getPositions().*.value` only when the margin does
not hold it. The first keeps the author's own `margin-*` meaning what CSS says (an absolute element's margin is added to
its offset, not replaced by it).
