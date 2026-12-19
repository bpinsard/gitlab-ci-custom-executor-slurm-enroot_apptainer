#!/bin/bash

VALIDATED_AGAINST_GITLAB_RUNNER_VERSION_MAJOR_MINOR=19.3

set -o errexit
set -o nounset
set -o pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}" )/.." > /dev/null 2>&1 && pwd)"
URL_DEFAULT="https://gitlab.kit.edu/"
CACHE_DIR_BASE_DEFAULT="$HOME/gitlab-runner/cache"
CI_WS_DEFAULT="$HOME/gitlab-runner"

function get_slurm_default_partition() {
set -o pipefail
{ scontrol show partition | grep -e "dev_\(single\|cpuonly\)" | cut -d= -f2; } || echo dev_cpuonly
set +o pipefail
}
DEFAULT_PARTITION_DEFAULT="$(get_slurm_default_partition)"

function show_help() {

cat <<EOF
This script eases the setup of the custom executor.
It accepts the following options:

    --url                                 The url of the gitlab ci coordinator
                                          default:
                                          $URL_DEFAULT

    --registration-token                  The registration token, to be obtained
                                          from the project page
                                          (Settings -> CI/CD -> Runners)
                                          on the gitlab web interface

    --name|--description                  A description for the runner

    --ce-repo                             The location of the custom executor code
                                          default:
                                          $REPO

    --container-backend                   The backend used for containerised jobs,
                                          i.e., "enroot", "apptainer" or "none".

    --cache-dir-base                      Directory where build cache is stored
                                          It will be created if it does not exist.
                                          Default:
                                          $CACHE_DIR_BASE_DEFAULT/<container-backend>

    --ci-ws                               Workspace for the internals
                                          of the custom executor.
                                          It will be created if it does not exist.
                                          Default:
                                          $CI_WS_DEFAULT

     --use-slurm                          Values accepted: yes/no.
                                          Whether to run the CI jobs in a slurm allocation
                                          or on the local node
                                          (where the runner has been launched).

    --default-partition                   The default Slurm partition to use
                                          (can be overridden using the right
                                          environment variables)
                                          default:
                                          $DEFAULT_PARTITION_DEFAULT

    --disable-gitlab-user-check           Disables the check on gitlab usernames
                                          that would otherwise happen
                                          at the configure stage of each job.
                                          Use this option only if you are sure
                                          that this runner will only be used
                                          to run pipelines for trusted individuals,

    --allowed-gitlab-users-file-path      File containing a list of gitlab usernames
                                          for the commits of which
                                          CI jobs can be executed by this runner.
                                          Will be used to store the content
                                          of the option "allowed-gitlab-users"

    --allowed-gitlab-users                Comma-separated list of gitlab usernames
                                          for the commits of which
                                          CI jobs can be executed by this runner.

    --allowed-images-file-path            File containing allowed images, one glob
                                          pattern per line (e.g. docker://myorg/*).
                                          Jobs using other images are rejected.
                                          Must not be writable by others.

    --runner-version-check-only           Only checks that
                                          the version of the gitlab-runner application
                                          matches the one
                                          that this script was tested against.

    --show-validated-runner-version-only  Show only the gitlab runner version
                                          that this script was tested against.

    --help                                Show this help and exit.

In case some of the needed information is not provided using
command line options, it will be asked for in an interactive way.

EOF
}

function check_gitlab_runner_version(){

[[ $(gitlab-runner --version | grep Version:) =~ Version:[[:space:]]+([0-9]+)\.([0-9]+)\.([0-9]+) ]]
local MAJOR=${BASH_REMATCH[1]}
local MINOR=${BASH_REMATCH[2]}
[ "$MAJOR.$MINOR" == "$VALIDATED_AGAINST_GITLAB_RUNNER_VERSION_MAJOR_MINOR" ] || {
    echo "This wrapper has not been manually tested with this gitlab runner version"
    echo "Please contact the maintainers."
    echo "Expected Version: $VALIDATED_AGAINST_GITLAB_RUNNER_VERSION_MAJOR_MINOR"
    echo "Found Version: ${BASH_REMATCH[0]}"
    exit 1
}

}






OPTSTRING=""
OPTSTRING+="url:"
OPTSTRING+=",registration-token:"
OPTSTRING+=",name:"
OPTSTRING+=",description:"
OPTSTRING+=",ce-repo:"
OPTSTRING+=",container-backend:"
OPTSTRING+=",cache-dir-base:"
OPTSTRING+=",ci-ws:"
OPTSTRING+=",default-partition:"
OPTSTRING+=",use-slurm:"
OPTSTRING+=",disable-gitlab-user-check"
OPTSTRING+=",allowed-gitlab-users-file-path:"
OPTSTRING+=",allowed-gitlab-users:"
OPTSTRING+=",allowed-images-file-path:"
OPTSTRING+=",show-validated-runner-version-only"
OPTSTRING+=",runner-version-check-only"
OPTSTRING+=",help"

export OPTSTRING


URL=""
REGISTRATION_TOKEN=""
NAME=""
CE_REPO=""
CONTAINER_BACKEND=""
CACHE_DIR_BASE=""
CI_WS=""
DEFAULT_PARTITION=""
USE_SLURM=""
DISABLE_GITLAB_USERS_CHECK=""
CI_ALLOWED_GITLAB_USERS_FILE=""
ALLOWED_GITLAB_USERS=""
CI_ALLOWED_IMAGES_FILE=""


SANITIZED_OPTIONS=$(getopt --name gitlab-runner-register-wrapper --longoptions "$OPTSTRING" -- "$0" "$@")
eval set -- "$SANITIZED_OPTIONS"


while [ $# -gt 0 ]
do
    case "$1" in
        --url)
            URL="$2"
            shift
            ;;
        --registration-token)
            REGISTRATION_TOKEN="$2"
            shift
            ;;
        --name|--description)
            NAME="$2"
            shift
            ;;
        --ce-repo)
            CE_REPO="$2"
            shift
            ;;
        --container-backend)
            CONTAINER_BACKEND="$2"
            shift
            ;;
        --cache-dir-base)
            CACHE_DIR_BASE="$2"
            shift
            ;;
        --ci-ws)
            CI_WS="$2"
            shift
            ;;
        --default-partition)
            DEFAULT_PARTITION="$2"
            shift
            ;;
        --help)
            show_help
            exit 0
            ;;
        --use-slurm)
            USE_SLURM="$2"
            shift
            ;;
        --disable-gitlab-user-check)
            DISABLE_GITLAB_USERS_CHECK=yes;
            ;;
        --allowed-gitlab-users-file-path)
            CI_ALLOWED_GITLAB_USERS_FILE="$2"
            shift;
            ;;
        --allowed-gitlab-users)
            ALLOWED_GITLAB_USERS="$2"
            shift;
            ;;
        --allowed-images-file-path)
            CI_ALLOWED_IMAGES_FILE="$2"
            shift;
            ;;
        --show-validated-runner-version-only)
            echo "$VALIDATED_AGAINST_GITLAB_RUNNER_VERSION_MAJOR_MINOR"
            exit 0;
            ;;
        --runner-version-check-only)
            VERSION_CHECK_ONLY=
            ;;
        --)
	        break
            ;;
        *)
            echo "Unexpected arguments or options:" "$@"
            exit 22
            ;;

    esac
    shift
done


# check_gitlab_runner_version

if [ -v VERSION_CHECK_ONLY ]
then
    exit 0
fi


if [ -z "$URL" ]
then
	echo "Gitlab instance url ($URL_DEFAULT):"
	read -r URL
    if [ -z "$URL" ]
    then
        URL="$URL_DEFAULT"
    fi
fi
if [ -z "$REGISTRATION_TOKEN" ]
then
	echo "Registration Token:"
	read -r REGISTRATION_TOKEN
fi
if [ -z "$NAME" ]
then
	echo "Name or description:"
	read -r NAME
fi
if [ -z "$CE_REPO" ]
then
    CE_REPO_DEFAULT="$REPO"
	echo "Location of the custom executor repository ($CE_REPO_DEFAULT):"
	read -er CE_REPO
    if [ -z "$CE_REPO" ]
    then
        CE_REPO="$CE_REPO_DEFAULT"
    fi
fi
while [[ ! "$CONTAINER_BACKEND" =~ ^(enroot|apptainer|none)$ ]]
do
    echo "Container backend ('apptainer', 'enroot' or 'none' - type unquoted):"
    read -er CONTAINER_BACKEND
done

if [ -z "$CACHE_DIR_BASE" ]
then
	echo -n "Location of the cache directory"
    echo "- will be created if it does not exist ($CACHE_DIR_BASE_DEFAULT):"
	read -er CACHE_DIR_BASE
    if [ -z "$CACHE_DIR_BASE" ]
    then
        CACHE_DIR_BASE="$CACHE_DIR_BASE_DEFAULT"
    fi
fi
if [ -z "$CI_WS" ]
then
	echo "Location of the Custom Executor Workspace ($CI_WS_DEFAULT):"
	read -er CI_WS
    if [ -z "$CI_WS" ]
    then
        CI_WS="$CI_WS_DEFAULT"
    fi
fi
if [ -z "$DEFAULT_PARTITION" ]
then
	echo "Name of the Slurm partition to use by default ($DEFAULT_PARTITION_DEFAULT):"
	read -er DEFAULT_PARTITION
    if [ -z "$DEFAULT_PARTITION" ]
    then
        DEFAULT_PARTITION="$DEFAULT_PARTITION_DEFAULT"
    fi
fi
while [[ ! "$USE_SLURM" =~ ^(yes|no)$ ]]
do
    echo "Use slurm? (yes/no):"
    read -er USE_SLURM
done


if [[ "$USE_SLURM" == yes ]]
then
    USE_SLURM_FLAG=useslurm
    DEFPART_ENV="--env DEFAULT_PARTITION=$DEFAULT_PARTITION"
elif [[ "$USE_SLURM" == no ]]
then
    USE_SLURM_FLAG=noslurm
    DEFPART_ENV=""
fi

if [ -z "$DISABLE_GITLAB_USERS_CHECK" ]
then
    if [ -z "$CI_ALLOWED_GITLAB_USERS_FILE" ]
    then
        echo "Location for the file containing the list of allowed gitlab users:"
        echo "(Leave empty to disable check on gitlab users)"
        read -er CI_ALLOWED_GITLAB_USERS_FILE
    fi
    if [ -n "$CI_ALLOWED_GITLAB_USERS_FILE" ]
    then
        echo "Creating allowed commiters file:"
        mkdir -p "$(dirname "$CI_ALLOWED_GITLAB_USERS_FILE")"
        touch "$CI_ALLOWED_GITLAB_USERS_FILE"

        if [ -z "$ALLOWED_GITLAB_USERS" ]
        then
            echo "Comma-separated list of allowed gitlab users (gitlab usernames):"
            read -er ALLOWED_GITLAB_USERS
        fi
        for gitlab_user in $(echo "$ALLOWED_GITLAB_USERS" | tr ',' ' ')
        do
            echo "Adding $gitlab_user to $CI_ALLOWED_GITLAB_USERS_FILE"
            echo "$gitlab_user" >> "$CI_ALLOWED_GITLAB_USERS_FILE"
        done

        CONFIG_CI_ALLOWED_GITLAB_USER_CHECK="--custom-config-args=$CI_ALLOWED_GITLAB_USERS_FILE"
    else
        echo "No check will be performed on gitlab users."
        CONFIG_CI_ALLOWED_GITLAB_USER_CHECK=""
    fi
else
   CONFIG_CI_ALLOWED_GITLAB_USER_CHECK=""
   if [ -n "$CI_ALLOWED_GITLAB_USERS_FILE" ]
   then
       echo "Error: --disable-gitlab-user-check and --allowed-gitlab-users-file-path are incompatible options"
       exit 1
   fi

   if [ -n "$ALLOWED_GITLAB_USERS" ]
   then
       echo "Error: --disable-gitlab-user-check and --allowed-gitlab-users are incompatible options"
       exit 1
   fi

fi





CONFIG_CI_ALLOWED_IMAGES=""
if [ -n "$CI_ALLOWED_IMAGES_FILE" ]
then
    CONFIG_CI_ALLOWED_IMAGES="--custom-config-args=$CI_ALLOWED_IMAGES_FILE"
    # the images file is the 4th positional argument: keep a slot for users file
    [ -n "$CONFIG_CI_ALLOWED_GITLAB_USER_CHECK" ] || CONFIG_CI_ALLOWED_GITLAB_USER_CHECK="--custom-config-args="
fi

SRC="$CE_REPO"/src

echo "Creating directories:"
echo "- Cache dir: $CACHE_DIR_BASE/$CONTAINER_BACKEND"
mkdir -p "$CACHE_DIR_BASE/$CONTAINER_BACKEND"
echo "- CI Workspace: $CI_WS"
mkdir -p "$CI_WS"

echo "Registering runner using ${CONTAINER_BACKEND} backend"

COMMAND=(gitlab-runner register \
    --non-interactive \
    --name="$NAME ($CONTAINER_BACKEND)" \
    --url="$URL" \
    --registration-token="$REGISTRATION_TOKEN" \
    --executor="custom" \
    --cache-dir="$CACHE_DIR_BASE/$CONTAINER_BACKEND" \
    --env CI_WS="$CI_WS" \
    "$DEFPART_ENV" \
    --custom_build_dir-enabled true\
    --custom-config-exec="$SRC/configure.sh" \
    --custom-config-exec-timeout=2000 \
    --custom-config-args="$CONTAINER_BACKEND" \
    --custom-config-args="$USE_SLURM_FLAG" \
    "$CONFIG_CI_ALLOWED_GITLAB_USER_CHECK" \
    "$CONFIG_CI_ALLOWED_IMAGES" \
    --custom-prepare-exec="$SRC/prepare.sh" \
    --custom-prepare-exec-timeout=200 \
    --custom-prepare-args="$CONTAINER_BACKEND" \
    --custom-prepare-args="$USE_SLURM_FLAG" \
    --custom-run-exec="$SRC/run.sh" \
    --custom-run-args="$CONTAINER_BACKEND" \
    --custom-run-args="$USE_SLURM_FLAG" \
    --custom-cleanup-exec="$SRC/cleanup.sh" \
    --custom-cleanup-exec-timeout=200 \
    --custom-cleanup-args="$CONTAINER_BACKEND" \
    --custom-cleanup-args="$USE_SLURM_FLAG" \
    --custom-graceful-kill-timeout=200 \
    --custom-force-kill-timeout=200)

${COMMAND[@]}
