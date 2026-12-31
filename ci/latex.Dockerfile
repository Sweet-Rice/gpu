FROM ubuntu:24.04
RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      ca-certificates git chktex latexmk lmodern \
      texlive-latex-recommended texlive-latex-extra \
      texlive-fonts-recommended \
 && rm -rf /var/lib/apt/lists/*
