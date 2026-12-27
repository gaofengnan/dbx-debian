FROM debian:bookworm

ARG dbx_VERSION
ARG BUILD_VERSION
ARG FULL_VERSION
ARG ARCH
ARG DBX_RELEASE
ARG DBX_DEPENDS

RUN mkdir -p /output/DEBIAN

# Upstream's .deb, verified and extracted by build_debian.sh: usr/bin/dbx,
# the icons and the .desktop file
COPY ${DBX_RELEASE}/usr /output/usr/
# Upstream files it under Development only; Database puts it with the other
# database tools
RUN sed -i -e "s/^Categories=.*/Categories=Development;Database;/" \
           /output/usr/share/applications/DBX.desktop
RUN mkdir -p /output/usr/share/doc/dbx

COPY output/DEBIAN/control /output/DEBIAN/
COPY output/DEBIAN/postinst /output/DEBIAN/postinst
COPY output/copyright /output/usr/share/doc/dbx/
COPY output/changelog.Debian /output/usr/share/doc/dbx/
COPY output/README.md /output/usr/share/doc/dbx/

RUN sed -i "s/FULL_VERSION/$FULL_VERSION/" /output/usr/share/doc/dbx/changelog.Debian
RUN sed -i "s/dbx_VERSION/$dbx_VERSION/" /output/DEBIAN/control
RUN sed -i "s/BUILD_VERSION/$BUILD_VERSION/" /output/DEBIAN/control
RUN sed -i "s/SUPPORTED_ARCHITECTURES/$ARCH/" /output/DEBIAN/control
RUN sed -i "s/DBX_DEPENDS/$DBX_DEPENDS/" /output/DEBIAN/control

# COPY keeps the host's file modes (a 002 umask gives group-writable files)
RUN chmod -R u=rwX,go=rX /output \
    && chmod 755 /output/usr/bin/dbx /output/DEBIAN/postinst

RUN dpkg-deb -Zxz --build /output /dbx_${FULL_VERSION}.deb
