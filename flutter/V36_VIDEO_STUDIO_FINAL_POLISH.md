# CreatorOS V36 — Professional Video Studio Final Polish

V36 builds on V35 and focuses on precision editing UX before Audio Studio work begins.

## Added
- Frame-step controls using the selected export FPS.
- Keyboard frame stepping with `,` and `.`.
- Frame-step controls in the Inspector.
- Persistent playhead readout in the bottom status bar.
- Timeline clip duration labels for faster editing decisions.
- Existing V35 save/open/autosave/recovery, render cancellation and progress retained.
- Existing V35 cross-platform media-controller abstraction retained.

## Keyboard
- Space: play/pause
- S: split
- Delete/Backspace: delete
- Ctrl/Cmd+Z: undo
- Ctrl/Cmd+Shift+Z: redo
- Left/Right: seek one second
- Comma/Period: seek one frame backward/forward

## Engineering note
Flutter SDK was not available in the build environment, so a Flutter compile/analyze result is not claimed. Node render-service syntax should be checked with `node --check` where Node is available.

## Next
After Video Studio is validated on a real Flutter environment, move to Audio Studio standardization rather than adding more disconnected features to Video Studio.
