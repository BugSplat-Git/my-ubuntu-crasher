# syntax=docker/dockerfile:1
FROM ubuntu:22.04
ENV DEBIAN_FRONTEND=noninteractive
RUN apt update -y
RUN apt install -y git python3 llvm clang curl ca-certificates

ENV HOME=/home/foo
ENV CRASHPAD_CHECKOUT_DIR=$HOME/Desktop/crashpad/crashpad
ENV CRASHPAD_BUILD_DIR=$CRASHPAD_CHECKOUT_DIR/out/Default
ENV PROJECT_DIR=$HOME/Desktop/github/my-ubuntu-crasher
ENV CRASHPAD_DIR=$PROJECT_DIR/crashpad
ENV OUT_DIR=$PROJECT_DIR/out
ENV MODULE_NAME=myUbuntuCrasher.out
ENV BUGSPLAT_DATABASE=fred
ENV BUGSPLAT_APP_NAME=myUbuntuCrasher
ENV BUGSPLAT_APP_VERSION=1.0.0

RUN mkdir -p $HOME/Desktop/github/my-ubuntu-crasher
COPY . $HOME/Desktop/github/my-ubuntu-crasher
WORKDIR $HOME/Desktop/github/my-ubuntu-crasher/scripts
# build.sh uploads symbols. Secret mounts give it the credentials without storing them in an image layer.
RUN --mount=type=secret,id=BUGSPLAT_CLIENT_ID,env=BUGSPLAT_CLIENT_ID \
    --mount=type=secret,id=BUGSPLAT_CLIENT_SECRET,env=BUGSPLAT_CLIENT_SECRET \
    ./build.sh
CMD ${OUT_DIR}/${MODULE_NAME}
