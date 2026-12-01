# Reproducible environment for this project: the Nix environment of default.nix (R 4.6.1,
# pinned R packages, brms/cogmod/stanli at fixed commits, Quarto) inside a container.
#
# The image holds the environment only; the project folder is mounted at run time, so
# downloaded models and all outputs are written to your copy of the repository.
#
# Build (from the project root):
#   docker build -t prequestions-env .
# Run the whole pipeline (see README.md, "Running it on your own computer"):
#   docker run --rm -v "$PWD":/project prequestions-env \
#     "Rscript scripts/download_models.R && Rscript -e 'targets::tar_make()'"

FROM nixos/nix:2.24.10

# Prebuilt R packages from the rstats-on-nix binary cache (the cache rix uses), so that
# packages are downloaded rather than compiled
RUN printf '%s\n' \
      'experimental-features = nix-command' \
      'substituters = https://cache.nixos.org https://rstats-on-nix.cachix.org' \
      'trusted-public-keys = cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY= rstats-on-nix.cachix.org-1:vdiiVgocg6WeJrODIqdprZRUrhi1JzhBnXv7aWI6+F0=' \
      'max-jobs = auto' \
      >> /etc/nix/nix.conf

WORKDIR /env
COPY default.nix .

# Build the environment once, at image build time: entering the shell builds (or
# downloads) every package, and its hook downloads the stanli runtime library for this
# platform into the image
RUN nix-shell /env/default.nix --run "Rscript -e 'cat(stanli::stanli_runtime_path(), \"\n\")'"

WORKDIR /project
# Every command runs inside the Nix environment, from the mounted project folder
ENTRYPOINT ["nix-shell", "/env/default.nix", "--run"]
CMD ["Rscript -e 'targets::tar_make()'"]
