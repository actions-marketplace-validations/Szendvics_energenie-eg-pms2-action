# Release Notes

This repository is designed to be published as a standalone GitHub Action
repository.

## Before First Publish

- create an empty GitHub repository, for example `Szendvics/energenie-eg-pms2-action`
- make the repository public if you want to publish it to GitHub Marketplace
- choose and add a license if you want to publish it publicly
- make sure `git user.name` and `git user.email` are configured locally

## One-Command Publish

If the repository does not exist locally as a git repository yet, the helper
script can initialize it, create the first commit, add the remote, push `main`,
create a semantic version tag, and update the moving major tag:

```bash
./scripts/publish-repo.sh git@github.com:Szendvics/energenie-eg-pms2-action.git
```

By default this publishes version `v1.0.0` and updates the moving `v1` tag.

To publish a different version:

```bash
./scripts/publish-repo.sh git@github.com:Szendvics/energenie-eg-pms2-action.git v1.1.0
```

## What The Script Does

The helper script:

1. initializes a git repository if needed
2. ensures the current branch is `main`
3. stages and commits the current worktree
4. configures the `origin` remote
5. pushes `main`
6. creates and pushes the exact version tag, for example `v1.1.0`
7. force-updates and pushes the moving major tag, for example `v1`

## After Publish

Consumers can use the action with:

```yaml
- uses: Szendvics/energenie-eg-pms2-action@v1
  with:
    operation: status
    outlet: all
    serial: ${{ vars.EG_PMS2_SERIAL }}
```
