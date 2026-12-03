#!/bin/bash
set -eu -o pipefail

function usage
{
    echo >&2 "USAGE: $0 <version> <repository>
    For example:
        $0 4.4.10 neo4j/neo4j-admin
        $0 5.10.0 neo4j/neo4j-admin
    Version and repository can also be set in the environment.
    For example:
        NEO4JVERSION=4.4.10 REPOSITORY=neo4j/neo4j-admin $0
        NEO4JVERSION=5.10.0 REPOSITORY=neo4j/neo4j-admin $0
    "
    exit 1
}

if [[ $# -eq 2 ]]; then
    NEO4JVERSION=${1}
    REPOSITORY=${2}
else
    if [[ -z ${NEO4JVERSION:-""} ]]; then
        echo >&2 "NEO4JVERSION is unset. Either set it in the environment or pass as argument to this script."
        usage
    fi
    if [[ -z ${REPOSITORY:-""} ]]; then
        echo >&2 "REPOSITORY is unset. Either set it in the environment or pass as argument to this script."
        usage
    fi
fi

ROOT_DIR=$( cd -- "$( dirname -- "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )
echo "root dir=$ROOT_DIR"
source "$ROOT_DIR/build-utils-common-functions.sh"

echo "Verifying access or failing fast, by re-tagging neo4j-admin:5, when successful it's a noop."
docker buildx imagetools create "${REPOSITORY}":5-community \
--tag "${REPOSITORY}:5"

echo "Publishing ${REPOSITORY}:${NEO4JVERSION}"

for os in "${SUPPORTED_IMAGE_OS[@]}"; do
  echo "Publishing ${REPOSITORY}:${NEO4JVERSION}-community-${os}"
  "${ROOT_DIR}/publish-neo4j-admin-image.sh" "${NEO4JVERSION}" "community" "${os}" "${REPOSITORY}"
  echo "Publishing ${REPOSITORY}:${NEO4JVERSION}-enterprise-${os}"
  "${ROOT_DIR}/publish-neo4j-admin-image.sh" "${NEO4JVERSION}" "enterprise" "${os}" "${REPOSITORY}"
done

echo "Adding extra tags..."

LATEST_DEBIAN="trixie"
LATEST_REDHAT="ubi10"
MAJOR=$(get_major_from_version "${NEO4JVERSION}")

if [[ "$MAJOR" == "5" ]]; then
    echo "Tagging ${MAJOR}..."
    docker buildx imagetools create "${REPOSITORY}:${NEO4JVERSION}-community-${LATEST_DEBIAN}" \
    --tag "${REPOSITORY}:${NEO4JVERSION}-community-debian" \
    --tag "${REPOSITORY}:${NEO4JVERSION}-community" \
    --tag "${REPOSITORY}:${NEO4JVERSION}" \
    --tag "${REPOSITORY}:${MAJOR}-community-${LATEST_DEBIAN}" \
    --tag "${REPOSITORY}:${MAJOR}-community-debian" \
    --tag "${REPOSITORY}:${MAJOR}-community" \
    --tag "${REPOSITORY}:${MAJOR}"

    docker buildx imagetools create "${REPOSITORY}:${NEO4JVERSION}-enterprise-${LATEST_DEBIAN}" \
    --tag "${REPOSITORY}:${NEO4JVERSION}-enterprise-debian" \
    --tag "${REPOSITORY}:${NEO4JVERSION}-enterprise" \
    --tag "${REPOSITORY}:${MAJOR}-enterprise-${LATEST_DEBIAN}" \
    --tag "${REPOSITORY}:${MAJOR}-enterprise-debian" \
    --tag "${REPOSITORY}:${MAJOR}-enterprise"

    docker buildx imagetools create "${REPOSITORY}:${NEO4JVERSION}-community-${LATEST_REDHAT}" \
    --tag "${REPOSITORY}:${NEO4JVERSION}-${LATEST_REDHAT}" \
    --tag "${REPOSITORY}:${MAJOR}-community-${LATEST_REDHAT}" \
    --tag "${REPOSITORY}:${MAJOR}-${LATEST_REDHAT}"

    docker buildx imagetools create "${REPOSITORY}:${NEO4JVERSION}-enterprise-${LATEST_REDHAT}" \
    --tag "${REPOSITORY}:${MAJOR}-enterprise-${LATEST_REDHAT}"


elif [[ "$MAJOR" -gt 2024 ]]; then
    echo "Tagging calver ${MAJOR}..."
    docker buildx imagetools create "${REPOSITORY}:${NEO4JVERSION}-community-${LATEST_DEBIAN}" \
    --tag "${REPOSITORY}:${NEO4JVERSION}-community-debian" \
    --tag "${REPOSITORY}:${NEO4JVERSION}-community" \
    --tag "${REPOSITORY}:${NEO4JVERSION}" \
    --tag "${REPOSITORY}:${MAJOR}-community-${LATEST_DEBIAN}" \
    --tag "${REPOSITORY}:${MAJOR}-community-debian" \
    --tag "${REPOSITORY}:${MAJOR}-community" \
    --tag "${REPOSITORY}:${MAJOR}" \
    --tag "${REPOSITORY}:community-${LATEST_DEBIAN}" \
    --tag "${REPOSITORY}:community-debian" \
    --tag "${REPOSITORY}:community" \
    --tag "${REPOSITORY}:${LATEST_DEBIAN}" \
    --tag "${REPOSITORY}:debian" \
    --tag "${REPOSITORY}:latest"

    docker buildx imagetools create "${REPOSITORY}:${NEO4JVERSION}-enterprise-${LATEST_DEBIAN}" \
    --tag "${REPOSITORY}:${NEO4JVERSION}-enterprise-debian" \
    --tag "${REPOSITORY}:${NEO4JVERSION}-enterprise" \
    --tag "${REPOSITORY}:${MAJOR}-enterprise-${LATEST_DEBIAN}" \
    --tag "${REPOSITORY}:${MAJOR}-enterprise-debian" \
    --tag "${REPOSITORY}:${MAJOR}-enterprise" \
    --tag "${REPOSITORY}:enterprise-${LATEST_DEBIAN}" \
    --tag "${REPOSITORY}:enterprise-debian" \
    --tag "${REPOSITORY}:enterprise"

    docker buildx imagetools create "${REPOSITORY}:${NEO4JVERSION}-community-${LATEST_REDHAT}" \
    --tag "${REPOSITORY}:${NEO4JVERSION}-community-redhat" \
    --tag "${REPOSITORY}:${MAJOR}-community-${LATEST_REDHAT}" \
    --tag "${REPOSITORY}:${MAJOR}-community-redhat" \
    --tag "${REPOSITORY}:community-${LATEST_REDHAT}" \
    --tag "${REPOSITORY}:community-redhat" \
    --tag "${REPOSITORY}:${LATEST_REDHAT}" \
    --tag "${REPOSITORY}:redhat"

    docker buildx imagetools create "${REPOSITORY}:${NEO4JVERSION}-enterprise-${LATEST_REDHAT}" \
    --tag "${REPOSITORY}:${NEO4JVERSION}-enterprise-redhat" \
    --tag "${REPOSITORY}:${MAJOR}-enterprise-${LATEST_REDHAT}" \
    --tag "${REPOSITORY}:${MAJOR}-enterprise-redhat" \
    --tag "${REPOSITORY}:enterprise-${LATEST_REDHAT}" \
    --tag "${REPOSITORY}:enterprise-redhat"
fi
