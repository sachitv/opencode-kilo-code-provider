# Contributing

Contributions are welcome. This project uses [Bun](https://bun.sh) 1.5.0 or newer only, no npm.

## Setup

```bash
git clone https://github.com/sachitv/opencode-kilo-code-provider.git
cd opencode-kilo-code-provider
bun install
```

## Development Commands

```bash
bun run verify     # typecheck + tests + build (run before pushing)
bun test         # run tests only
bun run typecheck # TypeScript type checking only
bun run build     # build dist/ output
```

## Installing Locally for Testing

### Option 1: Local file:// reference

Build the package and reference it directly in your OpenCode config:

```bash
bun run build
```

In `~/.config/opencode/opencode.json`, OpenCode 2 uses:

```jsonc
{
  "plugin": [
    ["file:///absolute/path/to/opencode-kilo-code-provider/dist", {
      "organizationId": "your_org_id"
    }]
  ]
}
```

For OpenCode 1 local development, use `file:///absolute/path/to/opencode-kilo-code-provider/dist/index.js` instead.

Restart OpenCode after changing the config.

### Option 2: From npm (published release)

```bash
bun add @sachitv/opencode-kilo-code-provider
```

```jsonc
{
  "plugin": [
    ["@sachitv/opencode-kilo-code-provider", { "organizationId": "your_org_id" }]
  ]
}
```

OpenCode 1 uses the same tuple form.

## Pull Request Checklist

- `bun run verify` passes (typecheck + tests + build)
- No secrets, API keys, or credentials in code or config
- Tests cover new functionality
- README updated if user-facing behavior changed

## Releasing

Releases are published automatically via GitHub Actions on tag push:

```bash
git tag v0.1.0
git push origin v0.1.0
```

The CI workflow builds, verifies, and publishes to npm using [npm OIDC trusted publishing](https://docs.npmjs.com/guides/publishing-packages-with-github-actions#publishing-to-npm-with-github-actions-using-oidc). No `NPM_TOKEN` secret is needed. You must configure the npm package for trusted publishing by linking the GitHub repository in your npm package settings (see npm's [trusted publishing guide](https://docs.npmjs.com/guides/publishing-packages-with-github-actions#connecting-the-repository-to-npm)).
