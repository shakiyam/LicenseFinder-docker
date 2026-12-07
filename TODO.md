# TODO

- TODO#1 Check the licenses of the gems the image redistributes, once license_finder allows rubyzip >= 3.4.0 and the rubyzip override in the Dockerfile is removed (until then Gemfile.lock does not match the gems in the image, so license_finder cannot resolve them). Add `dependency_decisions.yml` permitting the licenses license_finder reports for the image, a `license_finder` Make target that depends on `build` and is added to `all`, and a CI job running it that the `build` job needs. The image already has its gems on `GEM_PATH`, so it can scan the repository directly without `--from-image`; decide whether to adopt the shared `tools/license_finder.sh` from the sibling repositories or call the built image from the target. Verify with `make all` and by confirming the target fails when a reported license is removed from the decisions file

Next ID: TODO#2
