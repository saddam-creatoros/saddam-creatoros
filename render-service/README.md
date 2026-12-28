# CreatorOS V10 Render Service

Node.js + FFmpeg render foundation for real MP4 output.

## Setup
1. Install Node.js 20+ and FFmpeg.
2. `npm install`
3. `npm start`

## API
- `GET /health`
- `POST /upload` multipart field `media`
- `POST /render` JSON project
- `GET /jobs/:id`

The Flutter editor's project JSON is the contract. Each video clip should contain `sourcePath` pointing to an uploaded/local server-side media path. V10 currently renders trim + speed for video clips and concatenates them into a final MP4.

Audio mixing, text/caption burn-in, overlays, transitions, GPU acceleration and cloud object storage are intentionally the next render-engine layers.
