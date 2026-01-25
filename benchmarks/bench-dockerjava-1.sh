#!/usr/bin/env bash
# BENCHMARK: Keycloak startup time in Docker container
#
# IMPORTANT: To edit this file bump the version and save as a new file benchmark/bench-dockerjava-<version>.sh
#

readonly benchmark_version='1'
readonly benchmark_id="dockerjava-$benchmark_version"
readonly benchmark_dir='dockerjava-keycloak'

readonly docker_image="keycloak/keycloak"
readonly docker_tag="26.5"
readonly docker_digest="sha256:fb31a59deb46f746f2aaa25adc5da39ceccac4fd22d36a519562b0bf02e8df20"

prepare_benchmark() {
    mkdir -p "$WRK_PATH/$benchmark_dir"
    docker_login
    local image="${DOCKER_REGISTRY_DOMAIN}/${docker_image}:${docker_tag}@${docker_digest}"
    echo "[DEV BENCH] docker pull $image"
    docker pull "$image"
    echo "$db_context" > "$WRK_PATH/$benchmark_dir/.db.ok"
}

run_benchmark() {
    local image="${DOCKER_REGISTRY_DOMAIN}/${docker_image}:${docker_tag}@${docker_digest}"

    # Start container in detached mode
    docker run -d --rm --name dev-bench-docker "$image" start-dev

    success='false'
    # Follow logs until "Installed features:" appears
    while read LOGLINE; do
        if [[ "${LOGLINE}" == *"Installed features:"* ]]; then
            success='true'
            docker stop dev-bench-docker >/dev/null 2>&1
            break
        fi
    done < <(docker logs -f dev-bench-docker 2>&1)

    # Stop container if still running
    docker stop dev-bench-docker >/dev/null 2>&1 || true

    # Check if success
    if [ "$success" != 'true' ]; then
        echo "ERROR: Keycloak did not startup successfully"
        exit 1
    fi
}

collect_metrics_benchmark() {
    add_metric docker_version "$(docker version -f json | jq -r '.Server.Version')"
}
