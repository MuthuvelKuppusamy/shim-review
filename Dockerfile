FROM --platform=linux/amd64 ubuntu:noble@sha256:9a04f13b3f80ef056361e30868593b1cfd2279fe19e4081cb93a90bf56819d6a


RUN apt-get -qq update && DEBIAN_FRONTEND=noninteractive apt-get -qq --no-install-recommends install build-essential ca-certificates curl gpg gpg-agent git pesign=116-7 binutils=2.42-4ubuntu2.11 gcc-13=13.3.0-6ubuntu2~24.04.1

COPY . /shim-review

RUN mkdir -p /shimx64 /shimia32

#checkout the source
RUN curl -L -O https://github.com/rhboot/shim/releases/download/16.1/shim-16.1.tar.bz2 && tar -xvjf shim-16.1.tar.bz2 -C /shimx64

#compare the sha256sum and sha512sum of shim-16.1.tar.bz2 to continue the build, not matching fail docker build.
RUN echo 46319cd228d8f2c06c744241c0f342412329a7c630436fce7f82cf6936b1d603 shim-16.1.tar.bz2 | sha256sum -c
RUN echo ca5f80e82f3b80b622028f03ef23105c98ee1b6a25f52a59c823080a3202dd4b9962266489296e99f955eb92e36ce13e0b1d57f688350006bba45f2718f159fb shim-16.1.tar.bz2 | sha512sum -c

WORKDIR /shimx64/shim-16.1

RUN git apply /shim-review/patches/*.patch

RUN cp /shim-review/opentext.der /shimx64/shim-16.1/ && cp /shim-review/sbat.otzenworks.csv  /shimx64/shim-16.1/data/sbat.csv
RUN make DEBUG=1 SBAT_AUTOMATIC_DATE=2025051000 ENABLE_SHIM_HASH=true VENDOR_CERT_FILE=opentext.der ARCH=x86_64 'DEFAULT_LOADER=\\\\otgrubx64.efi' 
RUN mkdir -p /shim-16.1/build-x64 && cp shimx64.efi /shim-16.1/build-x64/

#Build for ia32 from fresh code
WORKDIR /

RUN tar -xvjf shim-16.1.tar.bz2 -C /shimia32

WORKDIR /shimia32/shim-16.1


RUN git apply /shim-review/patches/*.patch

RUN cp /shim-review/opentext.der /shimia32/shim-16.1 && cp /shim-review/sbat.otzenworks.csv  /shimia32/shim-16.1/data/sbat.csv
RUN setarch linux32 && make DEBUG=1 SBAT_AUTOMATIC_DATE=2025051000 ENABLE_SHIM_HASH=true VENDOR_CERT_FILE=opentext.der ARCH=ia32 'DEFAULT_LOADER=\\\\otgrubia32.efi'
RUN mkdir -p /shim-16.1/build-ia32 && cp shimia32.efi /shim-16.1/build-ia32/

#Compare current build with  submitted shim-review binaries, and source tar
RUN sha256sum /shim-16.1/build-ia32/shimia32.efi /shim-review/shimia32.efi /shim-16.1/build-x64/shimx64.efi /shim-review/shimx64.efi
RUN sha256sum /shim-16.1.tar.bz2 && sha512sum /shim-16.1.tar.bz2

