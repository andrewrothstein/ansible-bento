#!/usr/bin/env sh
set -e
DIR=$(mktemp -d)
trap 'rm -rf "$DIR"' EXIT

# platforms that must be present in every release
REQUIRED="linux_amd64 linux_arm64"

dl() {
    mirror=$1
    semver=$2
    lchecksums=$3
    app=$4
    os=$5
    arch=$6
    archive_type=${7:-tar.gz}
    platform="${os}_${arch}"
    file="${app}_${semver}_${platform}.${archive_type}"
    url="${mirror}/v${semver}/${file}"
    # example https://github.com/warpstreamlabs/bento/releases/download/v1.0.2/bento_1.0.2_linux_amd64.tar.gz
    sum=$(awk -v f="$file" '$2 == f || $2 == "*" f {print $1}' "$lchecksums")
    if [ -z "$sum" ]; then
        case " $REQUIRED " in
            *" $platform "*)
                echo "ERROR: $file missing from checksums for $semver" >&2
                exit 1
                ;;
        esac
        # upstream does not publish this platform for this version
        echo "NOTE: $semver has no $file; skipping" >&2
        return 0
    fi
    if ! printf '%s' "$sum" | grep -Eq '^[0-9a-f]{64}$'; then
        echo "ERROR: bad sha256 for $file: '$sum'" >&2
        exit 1
    fi
    printf "    # %s\n" "$url"
    printf "    %s: sha256:%s\n" "$platform" "$sum"
}

dl_ver() {
    mirror=$1
    semver=$2
    app=$3
    url="${mirror}/v${semver}/${app}_${semver}_checksums.txt"
    lchecksums="$DIR/${app}_${semver}_checksums.txt"
    if ! curl -fsSL --proto '=https' --tlsv1.2 -o "$lchecksums" "$url"; then
        echo "ERROR: failed to download $url" >&2
        exit 1
    fi

    printf "  # %s\n" "$url"
    printf "  '%s':\n" "$semver"

    dl "${mirror}" "${semver}" "${lchecksums}" "${app}" darwin amd64
    dl "${mirror}" "${semver}" "${lchecksums}" "${app}" darwin arm64
    dl "${mirror}" "${semver}" "${lchecksums}" "${app}" freebsd amd64
    dl "${mirror}" "${semver}" "${lchecksums}" "${app}" freebsd arm64
    dl "${mirror}" "${semver}" "${lchecksums}" "${app}" freebsd armv6
    dl "${mirror}" "${semver}" "${lchecksums}" "${app}" freebsd armv7
    dl "${mirror}" "${semver}" "${lchecksums}" "${app}" linux amd64
    dl "${mirror}" "${semver}" "${lchecksums}" "${app}" linux arm64
    dl "${mirror}" "${semver}" "${lchecksums}" "${app}" linux armv6
    dl "${mirror}" "${semver}" "${lchecksums}" "${app}" linux armv7
    dl "${mirror}" "${semver}" "${lchecksums}" "${app}" openbsd amd64
    dl "${mirror}" "${semver}" "${lchecksums}" "${app}" openbsd arm64
    dl "${mirror}" "${semver}" "${lchecksums}" "${app}" openbsd armv6
    dl "${mirror}" "${semver}" "${lchecksums}" "${app}" openbsd armv7
    dl "${mirror}" "${semver}" "${lchecksums}" "${app}" windows amd64
    dl "${mirror}" "${semver}" "${lchecksums}" "${app}" windows arm64
}

mirror() {
    github_org=$1
    github_project=$2
    echo "https://github.com/${github_org}/${github_project}/releases/download"
}

for v in "${@:-1.23.0}"; do
    dl_ver \
        "$(mirror "warpstreamlabs" "bento")" \
        "$v" \
        "bento"
done
