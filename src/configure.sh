#!/usr/bin/env bash
# https://docs.gitlab.com/runner/executors/custom.html#config

# This script configures a slurm job
# using the slurm OCI support

if [[ "${TRACE-0}" == "1" ]]; then set -o xtrace; fi
set -o nounset
set -o errexit
set -o pipefail
shopt -s inherit_errexit

BACKEND="$1"
USESLURM="$2"
ALLOWED_GITLAB_USERS_FILE="${3:-}"
ALLOWED_IMAGES_FILE="${4:-}"

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}" )" > /dev/null 2>&1 && pwd)"

#shellcheck source=./src/configure-include.sh
source "$SRC/configure-include.sh"

if [[ "$USESLURM" != "useslurm" && "$USESLURM" != "noslurm" ]]
then
    echo "[CONFIGURE] Error: second argument must be 'useslurm' or 'noslurm', got '$USESLURM'." >&2
    echo "            Check config_args in the [runners.custom] section of config.toml." >&2
    exit "$SYSTEM_FAILURE_EXIT_CODE"
fi

check_allowed_gitlab_user_list "$ALLOWED_GITLAB_USERS_FILE" "$(get_gitlab_username_from_job_token)"
check_allowed_images_list "$ALLOWED_IMAGES_FILE" "${CUSTOM_ENV_CI_JOB_IMAGE:-}" "${CUSTOM_ENV_IMAGEFILE:-}"

if [[ "$USESLURM" == "useslurm" ]]
then
    #shellcheck source=./src/configure-slurm-include.sh
    source "$SRC/configure-slurm-include.sh"

    check_custom_env_ci_ws_set

    export_all_slurm_custom_env_var_into_var_if_defined

    CI_BUILDS_DIR="$CUSTOM_ENV_CI_WS/$BACKEND/$CUSTOM_ENV_CI_CONCURRENT_ID"
    mkdir -p "$CI_BUILDS_DIR"

    WORKSPACE=$(determine_slurm_workspace "${CUSTOM_ENV_JOB_TIME_SEC:-600}" "${CUSTOM_ENV_REUSE_WORKSPACE:-ON}" )
    if [[ -z "$WORKSPACE" ]]
    then
        echo "[CONFIGURE] Error: could not determine a slurm workspace." >&2
        exit "$SYSTEM_FAILURE_EXIT_CODE"
    fi
    print_json_output_slurm "$CI_BUILDS_DIR" "$WORKSPACE"
fi

if [[ "$USESLURM" == "noslurm" ]]
then
    #shellcheck source=./src/configure-slurm-include.sh
    source "$SRC/configure-noslurm-include.sh"

    check_custom_env_ci_ws_set

    CI_BUILDS_DIR="$CUSTOM_ENV_CI_WS/$BACKEND/$CUSTOM_ENV_CI_CONCURRENT_ID"
    mkdir -p "$CI_BUILDS_DIR"

    print_json_output_noslurm "$CI_BUILDS_DIR"
fi
