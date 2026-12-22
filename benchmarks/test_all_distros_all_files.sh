#!/bin/bash
# test_all_distros_all_files.sh        --> run non-ascii scripts WITH Valgrind
# test_all_distros_all_files.sh -ascii --> run ascii-demos WITHOUT Valgrind.
# you can use valgrind on the ascii-demos, just un-comment the scripts,
# but remember to reduce the num of frames, otherwise it'll take too long to test

set -e
BINARY="echelon"

if [ "$1" = "-ascii" ]; then
    TESTS=(
        "matrix_rain.ech"
        "plasma_gen.ech"
        "rotate_1_cube.ech"
        "rotate_3_cubes.ech"
        "bouncing_banner_opt.ech"
        "bouncing_banner_1_large_cube.ech"
        "bouncing_banner_2_small_cubes.ech"
        "bouncing_logo_1_cube_fixed.ech"
        "bouncing_logo_1_cube_moving.ech"
    )
    LOG_DIR=""
else
    TESTS=(
        #"matrix_rain.ech"   # if you're testing the ascii-demos, remember to reduce the number of frames when using valgrind.
        #"plasma_gen.ech"
        #"rotate_1_cube.ech"
        #"rotate_3_cubes.ech"
        #"bouncing_banner_opt.ech"
        #"bouncing_banner_1_large_cube.ech"
        #"bouncing_banner_2_small_cubes.ech"
        #"bouncing_logo_1_cube_fixed.ech"
        #"bouncing_logo_1_cube_moving.ech"
        "qsort_stress_test.ech"
        "collatz_stress_test.ech"
        "hashset_stress_test_fast.ech"
        "hashset_fixed_bucket_stress_test.ech"
        "graph_stress_test_optimised.ech"
        "recursive_fibonacci_38.ech"
        "memory_allocate_stress_test.ech"
        "memory_fill_stress_test.ech"
        "fibonacci_unbalanced_bin_tree.ech"
        "nested_16_levels_IF_ELSE.ech"
    )
    LOG_DIR="/tmp/logs"
    mkdir -p "$LOG_DIR"
fi

DISTROS=(
    "fedora-dev:latest" "ubuntu-dev:latest" "debian-dev:latest"
    "arch-dev:latest" "opensuse-dev:latest" "kali-dev:latest" "rockylinux-devel:latest"
)

for test in "${TESTS[@]}"; do
    echo "testing file ---> $test"

    if [ "$1" = "-ascii" ]; then        # don't use valgrind on ascii demos
        RUN_CMD="./$BINARY -f $test"
    else
        RUN_CMD="valgrind -s --leak-check=full ./$BINARY -f $test 2>&1"
    fi

    if [ -n "$LOG_DIR" ]; then
        test_name="${test%.ech}"
        mkdir -p "$LOG_DIR/$test_name"
    fi

    for distro in "${DISTROS[@]}"; do
        echo "testing on distro ---> $distro"
        sleep 1
        distro_name="${distro/:/-}"

        if [ -z "$LOG_DIR" ]; then      # ascii demo mode
            docker run -t --rm --security-opt seccomp=unconfined \
                -v "$(pwd)":/test:z -w /test --user root \
                "$distro" \
                bash -c "
                    echo 'distro --> '\$(cat /etc/os-release | grep PRETTY_NAME | cut -d'=' -f2)
                    make clean >/dev/null 2>&1 || true
                    make
                    strip -s $BINARY 2>/dev/null || true
                    $RUN_CMD
                    sleep 2
                "
        else                            # valgrind test mode
            OUT_FILE="$LOG_DIR/$test_name/${distro_name}.txt"
            docker run --rm --security-opt seccomp=unconfined \
                -v "$(pwd)":/test:z -w /test --user root \
                "$distro" \
                bash -c "
                    echo 'distro --> '\$(cat /etc/os-release | grep PRETTY_NAME | cut -d'=' -f2)
                    make clean >/dev/null 2>&1 || true
                    make >/dev/null 2>&1
                    strip -s $BINARY 2>/dev/null || true
                    $RUN_CMD
                " > "$OUT_FILE"
        fi
    done
    echo ""
done

if [ -n "$LOG_DIR" ]; then
    echo "valgrind completed, all logs in --> $LOG_DIR"
fi
