# wolf-lutris

A Lutris container for [Games on Whales](https://games-on-whales.github.io/wolf/stable/).

It provides Lutris, Wine, Openbox, Xwayland, Vulkan libraries, and PulseAudio support for 64-bit and 32-bit games.

## Image

```text
ghcr.io/joshcollis/wolf-lutris:latest
```

An example Wolf app configuration is available at [`examples/wolf-lutris.toml`](examples/wolf-lutris.toml). Update its host paths before use.

Persistent data is stored in:

- `/home/retro` for Lutris configuration and user data
- `/var/lutris` for installed games

## Build

```sh
docker pull --platform linux/amd64 ghcr.io/games-on-whales/base-app:fedora
base=$(docker image inspect ghcr.io/games-on-whales/base-app:fedora --format '{{index .RepoDigests 0}}')

docker buildx build --pull --load --platform linux/amd64 \
  --no-cache-filter xwayland,runtime-deps,runtime \
  --target runtime \
  --build-arg BASE_IMAGE="$base" \
  --build-arg BASE_DIGEST="${base#*@}" \
  -t wolf-lutris:local .
```

## Test

```sh
docker buildx build --pull --load --platform linux/amd64 \
  --target test \
  --build-arg BASE_IMAGE="$base" \
  --build-arg BASE_DIGEST="${base#*@}" \
  -t wolf-lutris:test .

bash tests/lint.sh
python3 -m unittest discover -s tests -p 'test_*.py' -v
bash tests/xwayland.sh wolf-lutris:test
bash tests/run.sh wolf-lutris:test
bash tests/runtime-image.sh wolf-lutris:local
```

## Support and updates

CI resolves the current official GoW Fedora base to an immutable digest and builds
`linux/amd64` with `--pull`. Every run bypasses the package-stage cache, checks the
base's declared support end date (missing or expired dates fail closed), and runs
`dnf upgrade --refresh` within that Fedora release's signed repositories. There are
no COPRs/PPAs or cross-release DNF upgrades. Lutris, system Wine and GPU/audio
libraries follow Fedora packages, not an unverified claim of upstream "latest".

As checked on 2026-11-03, [upstream stable is v0.5.22](https://github.com/lutris/lutris/releases/latest)
(released 2026-02-25), and [Fedora 44 ships 0.5.22-1.fc44](https://packages.fedoraproject.org/pkgs/lutris/lutris/).
[Lutris recommends the official Fedora repositories](https://lutris.net/downloads).
If Fedora lags upstream, report the mismatch and review a supported signed route;
do not silently add an unsupported feed. Candidate OS/package versions and base
labels are recorded in CI's `acceptance-evidence` artifact; installed RPMs are also
listed in `/usr/share/wolf-lutris/packages.txt`.
The runtime contract checks supported Fedora and reviewed Lutris/Wine minimums;
it does not pin those packages to historical exact versions or prove "latest".

The private rootful Xwayland is checksum-verified upstream **24.1.15**, including
the [November 10 security fixes](https://lists.x.org/archives/xorg-announce/2026-November/003761.html),
with the rootful refresh patch. Its output/mode code is byte-identical to 24.1.14;
the patch still applies with zero fuzz. It makes rootful RandR fake modes reflect
the negotiated `-fakescreenfps`, not an unconditional 60 Hz. It does not change
rootless scheduling, Present fallback timers or Wayland frame callbacks.

The source-version guard is retained at 24.1.15: a newer Fedora upstream version
must prompt another source/security and behavioral review, not removal of the
guard or a DNF downgrade/version lock. Fedora RPM release/backport suffixes are
not compared; this is an upstream-version floor for the private server, not a
complete advisory scanner. `tests/xwayland.sh` exercises the real GoW init and
`/opt/gow/startup.sh` wrapper against isolated headless Sway parents: 60/90/120/144
Hz RandR modes, native window focus/resize/maximize/transients/destruction,
conflicting ambient Wayland settings, X authentication, parent mismatch/loss/mode
change, client exit/SIGTERM/X-server/WM loss, child/socket/cookie cleanup and HOME
leases/persistence. This focused check supplements, never replaces, Wine, GTK,
installer, multilib audio and exact-runtime acceptance. Present measurements are
recorded but are not an end-to-end frame-rate claim.

The inherited
GoW init, native parent handoff, multilib GPU/audio, HOME/game mounts and security
contract are unchanged. Refreshing the image does not mass-upgrade user runners
or Wine prefixes or migrate games.

Pull requests build and test only. Successful `main` push/manual runs and the
weekly **Monday 06:03 UTC** schedule publish `latest` and a unique SHA/run/attempt
tag. Both `tests/run.sh` and `tests/runtime-image.sh` must pass before the exact
tested runtime is exported, loaded and published without rebuilding. CPU/software
acceptance is not Moonlight/GPU/game acceptance. Publishing does not pull onto
Gill, deploy to Wolf, restart sessions or prove live adoption; those remain
separate operator actions.

### Non-publishing hosted review gate (Rowan)

Do not rerun the old failed run: it checks out the old SHA. A topic-branch push
alone does not trigger this workflow. After review, Rowan can publish a dedicated
non-`main` review branch at the exact candidate commit and manually dispatch
`image.yml` on that branch. Freeze the branch during verification; check that
the run's `head_sha`, checkout `git log -1`, and runtime revision label all match
the approved full SHA. Dispatch accepts a branch/tag ref, not an arbitrary SHA.
Alternatively, PR CI is non-publishing but checks the synthetic **merge SHA**,
not necessarily the reviewed head SHA.

Require hosted `ubuntu-24.04` success for lint/unit tests, both refreshed image
targets, focused Xwayland, `tests/run.sh` and `tests/runtime-image.sh`. Retain the
run/job/attempt IDs and `acceptance-evidence` artifact ID/digest, base digest,
package versions and tested runtime image ID. All export/publisher gates must be
skipped for the non-main run. Never dispatch `main` for review: manual runs,
main pushes and schedules can publish after acceptance. Local receipts are not
hosted-CI success or permission to publish/roll out; Rowan owns both decisions.

## License

MIT. See [`NOTICE.md`](NOTICE.md) for third-party software information.
