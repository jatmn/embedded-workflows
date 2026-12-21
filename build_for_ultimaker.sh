#!/usr/bin/env bash
# This fixture runs only on the fork. No package or image is published.
set -euo pipefail
test "$1" = -a
test "$(git -C child rev-parse HEAD)" = "d26b54cb82cee3f9db43ecb8f23c0fd328af8331"
test "$(git -C child/nested rev-parse HEAD)" = "968865d009422a610f25c371d90191d718f9160b"
test -s child/nested/scripts/generate_semver_version.sh
echo "Verified pinned child and nested repositories for $2"
case "$2" in
  build_docker_cache)
    mkdir docker-fixture
    cp child/nested/scripts/generate_semver_version.sh docker-fixture/
    printf '%s\n' 'FROM scratch' 'COPY generate_semver_version.sh /version.sh' > docker-fixture/Dockerfile
    docker build --network none --tag prepare-fixture:local docker-fixture
    docker image inspect prepare-fixture:local --format '{{.Id}}'
    ;;
  shellcheck)
    shellcheck ./build_for_ultimaker.sh
    ;;
  build)
    test "$BUILDTYPE" = PRODUCTION
    mkdir -p pkg/DEBIAN
    cat >pkg/DEBIAN/control <<EOF
Package: prepare-fixture
Version: ${RELEASE_VERSION}
Architecture: all
Maintainer: Test <test@example.invalid>
Description: Verify the version handoff on a synthetic package
EOF
    dpkg-deb --build --root-owner-group pkg prepare-fixture.deb
    test "$(dpkg-deb -f prepare-fixture.deb Version)" = "$RELEASE_VERSION"
    echo "Verified package version $RELEASE_VERSION"
    ;;
  *) exit 1 ;;
esac
