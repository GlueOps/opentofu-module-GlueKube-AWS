# Changelog

## [0.8.0](https://github.com/GlueOps/opentofu-module-GlueKube-AWS/compare/v0.7.1...v0.8.0) (2026-12-28)


### ⚠ BREAKING CHANGES

* log in to AWS with an IAM role instead of access keys ([#82](https://github.com/GlueOps/opentofu-module-GlueKube-AWS/issues/82))

### Features

* log in to AWS with an IAM role instead of access keys ([#82](https://github.com/GlueOps/opentofu-module-GlueKube-AWS/issues/82)) ([5c970d8](https://github.com/GlueOps/opentofu-module-GlueKube-AWS/commit/5c970d8763b45f4276942762a3e232884f79e73c))

## [0.7.1](https://github.com/GlueOps/opentofu-module-GlueKube-AWS/compare/v0.7.0...v0.7.1) (2026-12-16)


### Documentation

* reference calico_config from the captain tfvars in the example ([#77](https://github.com/GlueOps/opentofu-module-GlueKube-AWS/issues/77)) ([c9c1899](https://github.com/GlueOps/opentofu-module-GlueKube-AWS/commit/c9c1899baf904cda3ffaec262b32c13d88d81178))

## [0.7.0](https://github.com/GlueOps/opentofu-module-GlueKube-AWS/compare/v0.6.0...v0.7.0) (2026-12-10)


### Features

* **deps:** update glueops/github-actions-gluekube-e2e action to v1.3.0 ([#73](https://github.com/GlueOps/opentofu-module-GlueKube-AWS/issues/73)) ([3336a68](https://github.com/GlueOps/opentofu-module-GlueKube-AWS/commit/3336a684309587cd12107678411059773edeba9a))


### Bug Fixes

* pin provider versions, remove unused providers, commit lock files ([#75](https://github.com/GlueOps/opentofu-module-GlueKube-AWS/issues/75)) ([9ce15e6](https://github.com/GlueOps/opentofu-module-GlueKube-AWS/commit/9ce15e6fa8989821827c6b56fb3d44fa1f8f7dc7))

## [0.6.0](https://github.com/GlueOps/opentofu-module-GlueKube-AWS/compare/v0.5.0...v0.6.0) (2026-11-23)


### Features

* use shared cloud-init module; disable auto-updates and always reboot after upgrade ([#72](https://github.com/GlueOps/opentofu-module-GlueKube-AWS/issues/72)) ([427ca25](https://github.com/GlueOps/opentofu-module-GlueKube-AWS/commit/427ca25235e3192ea7ab48fc7006fa9aa5a85a63))


### Miscellaneous Chores

* drop config:recommended from renovate.json ([#68](https://github.com/GlueOps/opentofu-module-GlueKube-AWS/issues/68)) ([76a87c0](https://github.com/GlueOps/opentofu-module-GlueKube-AWS/commit/76a87c0253922115952a021f79a2eebd9ded7c1d))

## [0.5.0](https://github.com/GlueOps/opentofu-module-GlueKube-AWS/compare/v0.4.1...v0.5.0) (2026-10-16)


### Features

* add toggle for the bastion ([#57](https://github.com/GlueOps/opentofu-module-GlueKube-AWS/issues/57)) ([07cf616](https://github.com/GlueOps/opentofu-module-GlueKube-AWS/commit/07cf616c6488876c44db899e3a6693cd2283e9a1))


### Bug Fixes

* bump github-actions-gluekube-e2e to v1.1.1 to retry failed bastions ([#59](https://github.com/GlueOps/opentofu-module-GlueKube-AWS/issues/59)) ([e5a439e](https://github.com/GlueOps/opentofu-module-GlueKube-AWS/commit/e5a439e4cb07531e3b7fb2671cd039c3f37eb87e))
* change the default gluekube tag ([#62](https://github.com/GlueOps/opentofu-module-GlueKube-AWS/issues/62)) ([680a9b1](https://github.com/GlueOps/opentofu-module-GlueKube-AWS/commit/680a9b1f1787cc48cbcac49dd86b3a4959fbd84c))
* giving aws cloud-init more time (2 extra minutes) in e2e tests ([#61](https://github.com/GlueOps/opentofu-module-GlueKube-AWS/issues/61)) ([a93e2fb](https://github.com/GlueOps/opentofu-module-GlueKube-AWS/commit/a93e2fb1b0efe61b5235508a2796f91f1cc522bc))
* single Ubuntu Server AMI source; never replace instances on AMI change ([#65](https://github.com/GlueOps/opentofu-module-GlueKube-AWS/issues/65)) ([4a3112a](https://github.com/GlueOps/opentofu-module-GlueKube-AWS/commit/4a3112a15fd3cf210d0e2b4fb5959ba900c4d151))
* wait for NAT routes and route table associations before creating EC2 instances ([#55](https://github.com/GlueOps/opentofu-module-GlueKube-AWS/issues/55)) ([ee71cb1](https://github.com/GlueOps/opentofu-module-GlueKube-AWS/commit/ee71cb10066d02bd5d2a456c9ac7af4d5bdb4bf2))


### Miscellaneous Chores

* bumped the default gluekube tag version ([#58](https://github.com/GlueOps/opentofu-module-GlueKube-AWS/issues/58)) ([3047e19](https://github.com/GlueOps/opentofu-module-GlueKube-AWS/commit/3047e19dcc6c874b0e513d19df3a604fca5bc4e9))
* update latest gluekube ([#66](https://github.com/GlueOps/opentofu-module-GlueKube-AWS/issues/66)) ([7f79c1a](https://github.com/GlueOps/opentofu-module-GlueKube-AWS/commit/7f79c1af42dcd8ba4a3d824ffb04c3bbcb2a4c93))
* update to latest gluekube ([#64](https://github.com/GlueOps/opentofu-module-GlueKube-AWS/issues/64)) ([818a61d](https://github.com/GlueOps/opentofu-module-GlueKube-AWS/commit/818a61d76d7f311aaf44a8b4122ac95286ead04d))
* update to latest tags for gluekube ([#63](https://github.com/GlueOps/opentofu-module-GlueKube-AWS/issues/63)) ([c5b6d07](https://github.com/GlueOps/opentofu-module-GlueKube-AWS/commit/c5b6d07d6e314072b5f5d5eed2b472b5a7f63860))

## [0.4.1](https://github.com/GlueOps/opentofu-module-GlueKube-AWS/compare/v0.4.0...v0.4.1) (2026-08-28)


### Bug Fixes

* Clarify NAT gateway configuration in README ([#50](https://github.com/GlueOps/opentofu-module-GlueKube-AWS/issues/50)) ([fd28965](https://github.com/GlueOps/opentofu-module-GlueKube-AWS/commit/fd28965e5968b50af99e18699e84e55e0a817f00))

## [0.4.0](https://github.com/GlueOps/opentofu-module-GlueKube-AWS/compare/v0.3.0...v0.4.0) (2026-08-28)


### Features

* trigger new release ([#46](https://github.com/GlueOps/opentofu-module-GlueKube-AWS/issues/46)) ([8e7e009](https://github.com/GlueOps/opentofu-module-GlueKube-AWS/commit/8e7e009c15094a00bf142ba5e80d2ae53c779d7e))


### Bug Fixes

* fix the tag version in release please ([f22f054](https://github.com/GlueOps/opentofu-module-GlueKube-AWS/commit/f22f054c4719ab24616e7440f8a13882cb62d178))


### Miscellaneous Chores

* add Apache-2.0 LICENSE ([#35](https://github.com/GlueOps/opentofu-module-GlueKube-AWS/issues/35)) ([8db929c](https://github.com/GlueOps/opentofu-module-GlueKube-AWS/commit/8db929c32ab5718cfef74a08c86832d48b67e9bf))
* update e2e to latest version ([c0c1bf4](https://github.com/GlueOps/opentofu-module-GlueKube-AWS/commit/c0c1bf4c0b97425d9f8d91f9fa5a72e12370c2a5))
* Update gluekube_docker_tag in README.md ([#47](https://github.com/GlueOps/opentofu-module-GlueKube-AWS/issues/47)) ([2f30470](https://github.com/GlueOps/opentofu-module-GlueKube-AWS/commit/2f3047030b561d99d3f299735ba4ee7aaaa210af))
