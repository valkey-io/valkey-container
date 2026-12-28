# Quick reference

-	**Maintained by**:
	[the Valkey Community](https://github.com/valkey-io/valkey-container)

-	**Where to get help**:
	Please open an Issue stating your question on [the Valkey Community](https://github.com/valkey-io/valkey-container/issues).

# Supported tags and respective `Dockerfile` links

## Official releases
{official_releases}{release_candidates_section}{unstable_section}

What is [Valkey](https://github.com/valkey-io/valkey)?
--------------
Valkey is a high-performance data structure server that primarily serves key/value workloads.
It supports a wide range of native structures and an extensible plugin system for adding new data structures and access patterns.

# Security

For the ease of accessing Valkey from other containers via Docker networking, the "Protected mode" is turned off by default. This means that if you expose the port outside of your host (e.g., via `-p` on `docker run`), it will be open without a password to anyone. It is **highly** recommended to set a password (by supplying a config file) if you plan on exposing your Valkey instance to the internet. For further information, see the following links about Valkey security:

-	[Valkey documentation on security](https://valkey.io/topics/security/)
-	[Protected mode](https://valkey.io/topics/security/#protected-mode)
-	[A few things about security by antirez](http://antirez.com/news/96)

# How to use this image

## Start a valkey instance

```console
$ docker run --name some-valkey -d {container_repo_path}
```

## Start with persistent storage

```console
$ docker run --name some-valkey -d {container_repo_path} valkey-server --save 60 1 --loglevel warning
```

There are several different persistence strategies to choose from. This one will save a snapshot of the DB every 60 seconds if at least 1 write operation was performed (it will also lead to more logs, so the `loglevel` option may be desirable). If persistence is enabled, data is stored in the `/data` directory, which can be mounted using `-v /docker/host/dir:/data` (see [docs.docker volumes](https://docs.docker.com/engine/tutorials/dockervolumes/)).

## Connecting via `valkey-cli`

```console
$ docker run -it --network some-network --rm {container_repo_path} valkey-cli -h some-valkey
```

## Pass additional start arguments with environment variable

In case you'd like to configure the start arguments of `valkey-server`
with environment variable, you can pass them with `VALKEY_EXTRA_FLAGS`
without having to overwrite the CMD:
```console
$ docker run --env VALKEY_EXTRA_FLAGS='--save 60 1 --loglevel warning' {container_repo_path}
```

## Additionally, If you want to use your own valkey.conf ...

You can create your own Dockerfile that adds a valkey.conf from the context into /data/, like so.

```dockerfile
FROM {container_repo_path}
COPY valkey.conf /usr/local/etc/valkey/valkey.conf
CMD [ "valkey-server", "/usr/local/etc/valkey/valkey.conf" ]
```

Alternatively, you can specify something along the same lines with `docker run` options.

```console
$ docker run -v /myvalkey/conf:/usr/local/etc/valkey --name myvalkey {container_repo_path} valkey-server /usr/local/etc/valkey/valkey.conf
```

Where `/myvalkey/conf/` is a local directory containing your `valkey.conf` file. Using this method means that there is no need for you to have a Dockerfile for your valkey container.

The mapped directory should be writable, as depending on the configuration and mode of operation, Valkey may need to create additional configuration files or rewrite existing ones.

## Systemd startup notification with Podman Quadlet

Valkey supports startup notification to let systemd know it is ready to serve before its dependants are started. To use this, specify the following in your Quadlet service:

```systemd
[Container]
Image={container_image}:latest
Exec=valkey-server --supervised systemd
Notify=true
```

# Image Variants

The `valkey` images come in many flavors, each designed for a specific use case.

## `{container_repo_path}:<version>`

This is the defacto image. If you are unsure about what your needs are, you probably want to use this one. It is designed to be used both as a throw away container (mount your source code and start the container to start your app), as well as the base to build other images off of.

Some of these tags may have names like bookworm in them. These are the suite code names for releases of [Debian](https://wiki.debian.org/DebianReleases) and indicate which release the image is based on. If your image needs to install any additional packages beyond what comes with the image, you'll likely want to specify one of these explicitly to minimize breakage when there are new releases of Debian.

## `{container_repo_path}:<version>-alpine`

This image is based on the popular [Alpine Linux project](https://alpinelinux.org), available in [the `alpine` official image](https://hub.docker.com/_/alpine). Alpine Linux is much smaller than most distribution base images (~5MB), and thus leads to much slimmer images in general.

This variant is useful when final image size being as small as possible is your primary concern. The main caveat to note is that it does use [musl libc](https://musl.libc.org) instead of [glibc and friends](https://www.etalabs.net/compare_libcs.html), so software will often run into issues depending on the depth of their libc requirements/assumptions. See [this Hacker News comment thread](https://news.ycombinator.com/item?id=10782897) for more discussion of the issues that might arise and some pro/con comparisons of using Alpine-based images.

To minimize image size, it's uncommon for additional related tools (such as `git` or `bash`) to be included in Alpine-based images. Using this image as a base, add the things you need in your own Dockerfile (see the [`alpine` image description](https://hub.docker.com/_/alpine/) for examples of how to install packages if you are unfamiliar).

## `{container_repo_path}:<version>-pkg`

This variant installs the same Valkey release from the `.deb` packages the Valkey project publishes at [download.valkey.io](https://download.valkey.io/packaging/), instead of compiling Valkey from source during the image build. Otherwise it behaves like the other variants: same `/data` volume, same default user, and an entrypoint that differs only in how it handles `VALKEY_EXTRA_FLAGS` (see below).

This variant is currently published for `amd64` and `arm64` only, since that's what the upstream package repository provides; the other variants above cover more architectures than that. It is also published for GA releases only — there is no `-pkg` tag for a release candidate or for `unstable`, because no packages are built for those.

This variant also disables "Protected mode" (see Security, above), but by a different mechanism than the other variants use, and that difference is worth knowing about. The other variants patch the compiled-in default, so a config file you supply always wins. This variant instead sets `--protected-mode no` through the `VALKEY_EXTRA_FLAGS` environment variable, which `docker-entrypoint.sh` appends to the arguments of `valkey-server` and `valkey-sentinel` (and their `redis-server` and `redis-sentinel` names). Unlike the other variants, it does not append these flags to any other command the container is asked to run. That has two consequences:

-	If you supply your own config file with `protected-mode yes` set, this variant still starts with protected mode off: the appended flag is applied after your config file loads and wins. On the other variants, your config file's setting is respected, because protected mode there is a compiled-in default rather than an appended flag.
-	If you set your own `VALKEY_EXTRA_FLAGS` (see "Pass additional start arguments with environment variable", above), you replace the image's value rather than add to it, which re-enables protected mode. If you still want this image family's usual cross-container connectivity, include `--protected-mode no` in whatever flags you set.

# License

View [license information](https://github.com/valkey-io/valkey/blob/unstable/COPYING) for the software contained in this image.

As with all Docker images, these likely also contain other software which may be under other licenses (such as Bash, etc from the base distribution, along with any direct or indirect dependencies of the primary software being contained).

As for any pre-built image usage, it is the image user's responsibility to ensure that any use of this image complies with any relevant licenses for all software contained within.