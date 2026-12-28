# CreatorOS V47 — Professional Audio Effects Rack

V47 upgrades Audio Studio with a professional, non-destructive effects-rack workflow.

## Included
- Per-clip effects rack: EQ, Compressor, Reverb, Limiter, Noise Gate
- Effect presets: Clean Voice, Vocal, Podcast, Music, Master Safe, Custom
- Per-clip Effects Bypass
- Reset/Clean controls
- Existing automation, trim, speed, fade, pan and volume retained
- Multi-track mixdown and master bus retained
- Project schema V47 persists effect rack state and master settings
- Server applies effects through FFmpeg during mixdown

## Processing model
Edit -> Preview -> Effects Rack -> Track Mix -> Master Bus -> Export

## Validation
Node.js syntax check is required. Flutter CLI may be unavailable in the build environment, so Flutter compilation must be verified on a machine with Flutter installed.
