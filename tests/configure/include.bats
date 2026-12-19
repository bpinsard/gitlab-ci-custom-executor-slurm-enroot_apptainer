#!/usr/bin/env bash

function setup() {
    load '../test_helper/bats-support/load' # for run
    load '../test_helper/bats-assert/load'
    load '../test_helper/bats-file/load'
    load '../test-utils'
    PROJECT_ROOT="$(cd "$(dirname "$BATS_TEST_FILENAME" )/../.." > /dev/null 2>&1 && pwd)"

    load_mocks

    SRC="$PROJECT_ROOT/src"
    #shellcheck source=./src/configure-include.sh
    source "$SRC"/configure-include.sh

    TEST_PLAYGROUND="$PWD/configure-include-test-$BATS_TEST_NAME"
    echo "# Created test playground at $TEST_PLAYGROUND" >&3
    create_dir_or_error_if_exists "$TEST_PLAYGROUND"
    export MOCKLOGDIR="$TEST_PLAYGROUND"

    STARTDIR="${TEST_PLAYGROUND}"/start
    mkdir -p "$STARTDIR"
    cd "$STARTDIR" || exit
}


function teardown() {
    try_to_remove_dir "$TEST_PLAYGROUND"
}

@test "get_gitlab_username_from_job_token can read correctly the username in the json response" {

    run get_gitlab_username_from_job_token

    assert_output some.one

}

function make_allowed_images_file() {
    ALLOWED_IMAGES_FILE="$TEST_PLAYGROUND/allowed_images"
    printf '# comment\n\nmyorg/*\n  ubuntu:2[24].04  \n' > "$ALLOWED_IMAGES_FILE"
    chmod 600 "$ALLOWED_IMAGES_FILE"
}

@test "check_allowed_images_list passes when no file is given" {
    run check_allowed_images_list "" "anything"
    assert_success
}

@test "check_allowed_images_list passes when job has no image" {
    make_allowed_images_file
    run check_allowed_images_list "$ALLOWED_IMAGES_FILE" "" ""
    assert_success
}

@test "check_allowed_images_list accepts image matching a glob" {
    make_allowed_images_file
    run check_allowed_images_list "$ALLOWED_IMAGES_FILE" "myorg/sub/img:1" ""
    assert_success
}

@test "check_allowed_images_list ignores a docker:// prefix on the job image" {
    make_allowed_images_file
    run check_allowed_images_list "$ALLOWED_IMAGES_FILE" "docker://myorg/img:1" ""
    assert_success
}

@test "check_allowed_images_list rejects other transports not matched explicitly" {
    make_allowed_images_file
    run check_allowed_images_list "$ALLOWED_IMAGES_FILE" "oras://myorg/img:1" ""
    assert_failure
}

@test "check_allowed_images_list accepts exact name with padding and bracket pattern" {
    make_allowed_images_file
    run check_allowed_images_list "$ALLOWED_IMAGES_FILE" "ubuntu:22.04" ""
    assert_success
}

@test "check_allowed_images_list rejects image not matching" {
    make_allowed_images_file
    run check_allowed_images_list "$ALLOWED_IMAGES_FILE" "ubuntu:20.04" ""
    assert_failure
    assert_output --partial "not in allowed images list"
}

@test "check_allowed_images_list rejects a non-allowed IMAGEFILE" {
    make_allowed_images_file
    run check_allowed_images_list "$ALLOWED_IMAGES_FILE" "" "/tmp/evil.sif"
    assert_failure
}

@test "check_allowed_images_list rejects file writable by others" {
    make_allowed_images_file
    chmod 666 "$ALLOWED_IMAGES_FILE"
    run check_allowed_images_list "$ALLOWED_IMAGES_FILE" "ubuntu:22.04" ""
    assert_failure
    assert_output --partial "not writable by others"
}

@test "check_allowed_images_list fails when file is missing" {
    run check_allowed_images_list "$TEST_PLAYGROUND/nope" "ubuntu:22.04" ""
    assert_failure
    assert_output --partial "cannot read"
}
