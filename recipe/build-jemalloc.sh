#!/bin/bash
# Get an updated config.sub and config.guess
cp $BUILD_PREFIX/share/gnuconfig/config.* ./build-aux

set -exuo pipefail

# Static TLS has caused users to experience some errors of the form
# "libjemalloc.so.2: cannot allocate memory in static TLS block"
#
# We disable this feature until we better understand how to avoid loader errors
# of this type
if [[ ${target_platform} =~ linux.* ]]; then
  # Fixes:
  #  * With the old glibc version/headers, we also run into
  #    https://github.com/jemalloc/jemalloc/issues/1237
  EXTRA_CONFIGURE_ARGS=${EXTRA_CONFIGURE_ARGS:-}
  # aarch64 and ppc64le kernels can use 64K pages, but these builds run under
  # emulation with 4K pages, so configure would pick 4K and the library would
  # fail with "Unsupported system page size" on 64K systems.
  if [[ "${target_platform}" == "linux-aarch64" || "${target_platform}" == "linux-ppc64le" ]]; then
    EXTRA_CONFIGURE_ARGS="${EXTRA_CONFIGURE_ARGS} --with-lg-page=16"
  fi
  ./configure --prefix=${PREFIX} \
              --disable-static \
              --disable-tls \
              --disable-initial-exec-tls \
	      ${EXTRA_CONFIGURE_ARGS}
elif [[ "${target_platform}" == "osx-arm64" ]]; then
  ./configure --prefix=${PREFIX} \
              --disable-static \
              --with-lg-page=14 \
	      ${EXTRA_CONFIGURE_ARGS:-}
else
  ./configure --prefix=${PREFIX} \
              --disable-static \
              --disable-tls \
	      ${EXTRA_CONFIGURE_ARGS:-}
fi
make -j${CPU_COUNT}
make install


if [[ "${PKG_NAME}" == lib* ]]; then
  rm ${PREFIX}/bin/jemalloc-config
  rm ${PREFIX}/bin/jeprof
  rm ${PREFIX}/bin/jemalloc.sh
  rm ${PREFIX}/lib/pkgconfig/jemalloc.pc
fi
