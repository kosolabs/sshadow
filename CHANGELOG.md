# Changelog

## [1.9.0](https://github.com/kosolabs/sshadow/compare/v1.8.0...v1.9.0) (2026-12-31)


### Features

* install and start the server agent after connecting ([#561](https://github.com/kosolabs/sshadow/issues/561)) ([c3b53d8](https://github.com/kosolabs/sshadow/commit/c3b53d83d22862206c54173141c164fff3b70c5e))
* keep server changes made while an edit uploads ([#567](https://github.com/kosolabs/sshadow/issues/567)) ([1c71e2f](https://github.com/kosolabs/sshadow/commit/1c71e2f504c228b29652fd8bcf27e9674ffebbfc))
* let the server agent watch folders ([#570](https://github.com/kosolabs/sshadow/issues/570)) ([d5d387f](https://github.com/kosolabs/sshadow/commit/d5d387f6c9ac43a743cddffcce4a71ef0a3297b0))
* remove old server agents from the server ([#569](https://github.com/kosolabs/sshadow/issues/569)) ([ad5ba76](https://github.com/kosolabs/sshadow/commit/ad5ba76bff167ce24d830f472544475fe2239115))
* restart the server agent when it stops or hangs ([#582](https://github.com/kosolabs/sshadow/issues/582)) ([a449984](https://github.com/kosolabs/sshadow/commit/a449984f6bd3b9a9362652de11c17bb81fd063ae))
* say when the server agent is unavailable, and log why ([#595](https://github.com/kosolabs/sshadow/issues/595)) ([daa5658](https://github.com/kosolabs/sshadow/commit/daa5658a18c850bcfe750ccadfaeab32f5c04ef3))
* show connections in blue while the server agent runs ([#564](https://github.com/kosolabs/sshadow/issues/564)) ([6a409a9](https://github.com/kosolabs/sshadow/commit/6a409a9c4e2a8becaa5a82ac5f5f1705eb1da0bf))
* show server changes right away while the agent runs ([#571](https://github.com/kosolabs/sshadow/issues/571)) ([d9aea15](https://github.com/kosolabs/sshadow/commit/d9aea1590adc48753d719bb1b47dce6ebc14610d))
* turn the server agent on for every connection in Settings ([#562](https://github.com/kosolabs/sshadow/issues/562)) ([f9eba59](https://github.com/kosolabs/sshadow/commit/f9eba598c6878b6a2c77f2d0e5d4b47cee20557e))


### Bug Fixes

* empty the Event Log window when it is cleared ([#590](https://github.com/kosolabs/sshadow/issues/590)) ([1c7cab6](https://github.com/kosolabs/sshadow/commit/1c7cab63b0e27913a23ba4e345af37b9cd092da7))
* improve the French translation after a native review ([#593](https://github.com/kosolabs/sshadow/issues/593)) ([73e438f](https://github.com/kosolabs/sshadow/commit/73e438f0b2e49a817adb92c133e0a78ffe0a77c8))
* improve the Japanese translation after a native review ([#592](https://github.com/kosolabs/sshadow/issues/592)) ([18cebe6](https://github.com/kosolabs/sshadow/commit/18cebe61a1b966e41530e3cb840b256a20d98f63))


### Performance Improvements

* keep the Event Log responsive while events arrive ([#589](https://github.com/kosolabs/sshadow/issues/589)) ([f96cc3d](https://github.com/kosolabs/sshadow/commit/f96cc3d7bfa9f558a3dd76681c7e6856f3fafa65))

## [1.8.0](https://github.com/kosolabs/sshadow/compare/v1.7.0...v1.8.0) (2026-12-12)


### Features

* guide new users to the Enable button in Finder ([#545](https://github.com/kosolabs/sshadow/issues/545)) ([3b1bf9d](https://github.com/kosolabs/sshadow/commit/3b1bf9db8a005350cee08725234ff46758511ac9))
* translate SSHadow into French ([#557](https://github.com/kosolabs/sshadow/issues/557)) ([7c06af5](https://github.com/kosolabs/sshadow/commit/7c06af5e13609ab350e2f12857f308fe7917ee6a))
* translate SSHadow into Japanese ([#555](https://github.com/kosolabs/sshadow/issues/555)) ([d65eee0](https://github.com/kosolabs/sshadow/commit/d65eee0c58945bd7aad69c47bf2cd51c09d30f28)), closes [#550](https://github.com/kosolabs/sshadow/issues/550)
* translate SSHadow into Spanish ([#556](https://github.com/kosolabs/sshadow/issues/556)) ([69b691c](https://github.com/kosolabs/sshadow/commit/69b691cc7553b9647f0b896d752465f596430cbe))
* warn before moving items out of SSHadow in Finder ([#551](https://github.com/kosolabs/sshadow/issues/551)) ([234431e](https://github.com/kosolabs/sshadow/commit/234431ece13c3510862e2eef1eae2ce24fab060d)), closes [#531](https://github.com/kosolabs/sshadow/issues/531)


### Bug Fixes

* accept Finder tags and extended attributes without a fault ([#552](https://github.com/kosolabs/sshadow/issues/552)) ([0fc67b4](https://github.com/kosolabs/sshadow/commit/0fc67b4a676ee5cd3c936ea5c54fe55bef23865a)), closes [#533](https://github.com/kosolabs/sshadow/issues/533)
* ask for confirmation before removing a connection ([#544](https://github.com/kosolabs/sshadow/issues/544)) ([3c4bf93](https://github.com/kosolabs/sshadow/commit/3c4bf939707fca7ca240cc766029c55be8df6f01))
* ask for the hostname first when adding a connection ([#542](https://github.com/kosolabs/sshadow/issues/542)) ([521a4ab](https://github.com/kosolabs/sshadow/commit/521a4abd040ab6514d79ec73a8c0a722201c29d6))
* keep files that are only on this Mac when a connection is turned off ([#546](https://github.com/kosolabs/sshadow/issues/546)) ([e74df1a](https://github.com/kosolabs/sshadow/commit/e74df1ad709be384dae51af429e23bd70a195108))
* stop logging "No changes on server" in the Event Log ([#553](https://github.com/kosolabs/sshadow/issues/553)) ([2648436](https://github.com/kosolabs/sshadow/commit/2648436e2504d720d407ec2ed1a781b172a87533))

## [1.7.0](https://github.com/kosolabs/sshadow/compare/v1.6.1...v1.7.0) (2026-12-10)


### Features

* support Tailscale SSH authentication ([#538](https://github.com/kosolabs/sshadow/issues/538)) ([baf1d64](https://github.com/kosolabs/sshadow/commit/baf1d647cbf0c2cb33ac34991fb0b3d11c97edaf))


### Bug Fixes

* stop connecting as soon as the connection is cancelled ([#540](https://github.com/kosolabs/sshadow/issues/540)) ([83eb6e3](https://github.com/kosolabs/sshadow/commit/83eb6e32bb92f182c021deb8bebc5eb9cea988bd))

## [1.6.1](https://github.com/kosolabs/sshadow/compare/v1.6.0...v1.6.1) (2026-12-10)


### Performance Improvements

* write folder listings to the database in one batch ([#535](https://github.com/kosolabs/sshadow/issues/535)) ([b381d8e](https://github.com/kosolabs/sshadow/commit/b381d8ea0368d940b7ccd08ceb23f1e2ef6bc34c))

## [1.6.0](https://github.com/kosolabs/sshadow/compare/v1.5.1...v1.6.0) (2026-11-28)


### Features

* credit Koso Labs and link to issues in the About window ([#522](https://github.com/kosolabs/sshadow/issues/522)) ([33ddcce](https://github.com/kosolabs/sshadow/commit/33ddcce29f672b26b6f6b5a5c4b2b241f8bc86f5))
* open Connections on relaunch and when there are no connections ([#520](https://github.com/kosolabs/sshadow/issues/520)) ([510ec1f](https://github.com/kosolabs/sshadow/commit/510ec1f91e66dbfdadc3e6e8938ea87833e0b18b))
* show a connected connection in Finder from the Connections window ([#524](https://github.com/kosolabs/sshadow/issues/524)) ([9d8ffbf](https://github.com/kosolabs/sshadow/commit/9d8ffbf8d2f2d9225976f3b98308b896b608c8a4))


### Bug Fixes

* send Report an Issue to the issue template chooser ([#525](https://github.com/kosolabs/sshadow/issues/525)) ([c9d02a2](https://github.com/kosolabs/sshadow/commit/c9d02a286a63656d17a3c891127ceea5fd0d6caa))

## [1.5.1](https://github.com/kosolabs/sshadow/compare/v1.5.0...v1.5.1) (2026-11-12)


### Bug Fixes

* make the hovered transfers menu item readable on macOS 15 ([#514](https://github.com/kosolabs/sshadow/issues/514)) ([b654e82](https://github.com/kosolabs/sshadow/commit/b654e8263fd03749078eab2b0a34fe2068e05a57))

## [1.5.0](https://github.com/kosolabs/sshadow/compare/v1.4.0...v1.5.0) (2026-11-12)


### Features

* show unreachable hosts as "Host unreachable" instead of Other ([#513](https://github.com/kosolabs/sshadow/issues/513)) ([84046c6](https://github.com/kosolabs/sshadow/commit/84046c6777c9ad7f30e720690b4dc155cdd78f99))
* split Connections and Settings into separate windows ([#511](https://github.com/kosolabs/sshadow/issues/511)) ([804f359](https://github.com/kosolabs/sshadow/commit/804f359f10515253fbbd81ce207290e59250ee2d))

## [1.4.0](https://github.com/kosolabs/sshadow/compare/v1.3.0...v1.4.0) (2026-11-12)


### Features

* cap the Event Log window at 10,000 entries and show the total ([#510](https://github.com/kosolabs/sshadow/issues/510)) ([ffdec77](https://github.com/kosolabs/sshadow/commit/ffdec777b123c54d4d088bd21932d667cafce46d))
* keep the Event Log across relaunches ([#507](https://github.com/kosolabs/sshadow/issues/507)) ([01e59e0](https://github.com/kosolabs/sshadow/commit/01e59e004bc0f411707006248c09cccb06476b03))
* move the server's copy to the trash on conflict ([#501](https://github.com/kosolabs/sshadow/issues/501)) ([ee0aef1](https://github.com/kosolabs/sshadow/commit/ee0aef1f9aeea221a131888b5d1d7ac3e06a6ecd))
* move the server's copy to the trash on edit and delete conflicts ([#504](https://github.com/kosolabs/sshadow/issues/504)) ([5a5b689](https://github.com/kosolabs/sshadow/commit/5a5b689023844cdc84bed01299bfc777d116f273))
* query the Event Log from the store ([#508](https://github.com/kosolabs/sshadow/issues/508)) ([1101771](https://github.com/kosolabs/sshadow/commit/1101771dd3ae41b0efa97e63e12e2955f768752d))
* show conflicts as notices in the Event Log ([#506](https://github.com/kosolabs/sshadow/issues/506)) ([723ef24](https://github.com/kosolabs/sshadow/commit/723ef2473483a16948aac27c647cfd88ba4f8b5c))

## [1.3.0](https://github.com/kosolabs/sshadow/compare/v1.2.1...v1.3.0) (2026-11-11)


### Features

* add General and Advanced settings pages ([#495](https://github.com/kosolabs/sshadow/issues/495)) ([292ab7d](https://github.com/kosolabs/sshadow/commit/292ab7d9be38c85d098a077f8a61a313fce021e0))
* add Open at Login to General settings ([#497](https://github.com/kosolabs/sshadow/issues/497)) ([f5be128](https://github.com/kosolabs/sshadow/commit/f5be128d2e6e195c78c2af0d797b27109ac8f3a8))
* apply sync settings and ignore files without reconnecting ([#498](https://github.com/kosolabs/sshadow/issues/498)) ([25efcef](https://github.com/kosolabs/sshadow/commit/25efcefa51195e30b31cacec800bc3a9ddb18500))


### Bug Fixes

* poll after ignore file changes when checking manually ([#499](https://github.com/kosolabs/sshadow/issues/499)) ([029bc71](https://github.com/kosolabs/sshadow/commit/029bc71e7de92130afe903c11720f72ca7aa554a))

## [1.2.1](https://github.com/kosolabs/sshadow/compare/v1.2.0...v1.2.1) (2026-11-10)


### Bug Fixes

* adopt swift-russh 0.4.0 ([#483](https://github.com/kosolabs/sshadow/issues/483)) ([b7b8538](https://github.com/kosolabs/sshadow/commit/b7b85385c57869e93053e5637cda9529a6f32ae0))
* keep a stalled File Provider domain from wedging its connection ([#489](https://github.com/kosolabs/sshadow/issues/489)) ([421cd22](https://github.com/kosolabs/sshadow/commit/421cd22f77cddda1624aeab2ff5339b7a3902217))
* retry items that failed while SSHadow wasn't running ([#493](https://github.com/kosolabs/sshadow/issues/493)) ([08e9236](https://github.com/kosolabs/sshadow/commit/08e923675c10d66bfa0d7ef7b6f8ef3a6e29285f))


### Reverts

* wait for File Provider's domain restarts before relaunching ([#492](https://github.com/kosolabs/sshadow/issues/492)) ([b68348b](https://github.com/kosolabs/sshadow/commit/b68348b63a01ff7c5a57f74699c12002d0f882c6))

## [1.2.0](https://github.com/kosolabs/sshadow/compare/v1.1.0...v1.2.0) (2026-11-09)


### Features

* replace SwiftLibSSH with SwiftRussh ([#482](https://github.com/kosolabs/sshadow/issues/482)) ([2b08498](https://github.com/kosolabs/sshadow/commit/2b0849817f1289ed928a4ceb42a1271438ce52f1))


### Bug Fixes

* let libssh try each resolved address when connecting ([#480](https://github.com/kosolabs/sshadow/issues/480)) ([4ad72ef](https://github.com/kosolabs/sshadow/commit/4ad72ef0feceb1b7aa618db58e81053344881e3e))

## [1.1.0](https://github.com/kosolabs/sshadow/compare/v1.0.1...v1.1.0) (2026-11-06)


### Features

* verify server host keys ([#478](https://github.com/kosolabs/sshadow/issues/478)) ([d4a6285](https://github.com/kosolabs/sshadow/commit/d4a6285eba34de24077ce658210a3ce8c5aac10e))

## [1.0.1](https://github.com/kosolabs/sshadow/compare/v1.0.0...v1.0.1) (2026-11-02)


### Bug Fixes

* reset the connection editor when switching connections ([#472](https://github.com/kosolabs/sshadow/issues/472)) ([c2cae94](https://github.com/kosolabs/sshadow/commit/c2cae941dff02d979b1e861976cf2d255ed13508))

## [1.0.0](https://github.com/kosolabs/sshadow/compare/v0.18.1...v1.0.0) (2026-11-02)


### Miscellaneous Chores

* release 1.0.0 ([#470](https://github.com/kosolabs/sshadow/issues/470)) ([f049e3d](https://github.com/kosolabs/sshadow/commit/f049e3d4776fbfa0b945adaf7241f3f4917bffc2))

## [0.18.1](https://github.com/kosolabs/sshadow/compare/v0.18.0...v0.18.1) (2026-11-02)


### Bug Fixes

* hold the extension's requests until Core says it's ready, so they don't arrive before the session is online ([#465](https://github.com/kosolabs/sshadow/issues/465)) ([46b210f](https://github.com/kosolabs/sshadow/commit/46b210f76b713785bc2071b9d8499ff47c73ed2c))
* make hovered menu items readable on macOS 15 ([#457](https://github.com/kosolabs/sshadow/issues/457)) ([2ced3d3](https://github.com/kosolabs/sshadow/commit/2ced3d34bd24d548b7e88c9849c6c22cc614bf11))
* run moves one at a time so a move can't use a path an earlier move just changed, and refresh the folder an item moves out of ([#467](https://github.com/kosolabs/sshadow/issues/467)) ([360a6aa](https://github.com/kosolabs/sshadow/commit/360a6aab4cbe8185cab4ae8ef71b65b3aca7f294))
* send the whole watched set on every change, and again when Core comes online ([#462](https://github.com/kosolabs/sshadow/issues/462)) ([c19f755](https://github.com/kosolabs/sshadow/commit/c19f755c209ddb06369dbde23c7e235f7f4b36d8))
* skip sending the watched set while Core is disconnected, and ask for it again after every reconnect ([#464](https://github.com/kosolabs/sshadow/issues/464)) ([cd84a5d](https://github.com/kosolabs/sshadow/commit/cd84a5d60462b98a027bfdfd40489333196609e4))
* version files by a revision that only changes with their contents ([#468](https://github.com/kosolabs/sshadow/issues/468)) ([07b7928](https://github.com/kosolabs/sshadow/commit/07b7928f0c5e390c8a5ad6b933213cea78f96f55))

## [0.18.0](https://github.com/kosolabs/sshadow/compare/v0.17.0...v0.18.0) (2026-10-31)


### Features

* add button to clear status on connection failure ([#445](https://github.com/kosolabs/sshadow/issues/445)) ([f1c0538](https://github.com/kosolabs/sshadow/commit/f1c053802962d22b9695c5ebbccd68eebda78a0e))
* add Finder, pause/resume, check and copy actions to profile context menu ([#447](https://github.com/kosolabs/sshadow/issues/447)) ([674bd1b](https://github.com/kosolabs/sshadow/commit/674bd1be95c5eb0b6e7be5f21f379da56b4236ce))
* add search and filters to the event log and log each remote change ([#448](https://github.com/kosolabs/sshadow/issues/448)) ([989fcdd](https://github.com/kosolabs/sshadow/commit/989fcdd63b224fa139c3e111298d0bb13b017438))
* explain how to fix another copy of SSHadow interfering ([#454](https://github.com/kosolabs/sshadow/issues/454)) ([f8c4c51](https://github.com/kosolabs/sshadow/commit/f8c4c5121f4a9cc6ff37b38c3c9053075c323611))
* go offline when another copy of SSHadow's extension connects ([#451](https://github.com/kosolabs/sshadow/issues/451)) ([365ef83](https://github.com/kosolabs/sshadow/commit/365ef83cd4442a88753249b35169ed38308ce361))
* go offline with a fix when SSHadow can't connect to its extension ([#455](https://github.com/kosolabs/sshadow/issues/455)) ([ee47f50](https://github.com/kosolabs/sshadow/commit/ee47f505e70330cb28dbf430555468f411edf397))
* improve onboarding with prompts for the first connection ([#443](https://github.com/kosolabs/sshadow/issues/443)) ([7149437](https://github.com/kosolabs/sshadow/commit/71494376d03f59fb94d7acffc2f3723cce4e223b))


### Bug Fixes

* finish tearing down a lost connection even when its task is cancelled ([#449](https://github.com/kosolabs/sshadow/issues/449)) ([847e094](https://github.com/kosolabs/sshadow/commit/847e094ddf9d981aafc0d078b16d0e57c4b51e96))
* keep both copies when a new file's name is already taken on the server ([#456](https://github.com/kosolabs/sshadow/issues/456)) ([3895b40](https://github.com/kosolabs/sshadow/commit/3895b405a14f6912eb7dc3187ae933fc4451e02f))

## [0.17.0](https://github.com/kosolabs/sshadow/compare/v0.16.5...v0.17.0) (2026-10-29)


### Features

* add ignore file names to connection settings ([#414](https://github.com/kosolabs/sshadow/issues/414)) ([7388d31](https://github.com/kosolabs/sshadow/commit/7388d31dc85420c0a638283d6792f06f4587957e))
* add support for tracking materialized items in the app ([#435](https://github.com/kosolabs/sshadow/issues/435)) ([9803ab6](https://github.com/kosolabs/sshadow/commit/9803ab60c8d9f6d1fdf141bf0c6805bb5f8d10c7))
* do not download ignored items ([#420](https://github.com/kosolabs/sshadow/issues/420)) ([13f35ca](https://github.com/kosolabs/sshadow/commit/13f35ca95575fa151ea692237f9a1d48f24cbf85))
* do not upload ignored items ([#416](https://github.com/kosolabs/sshadow/issues/416)) ([bacce29](https://github.com/kosolabs/sshadow/commit/bacce29a700aa73433b402932de82bd7e4dff604))
* hide ignored folders once nothing in them is downloaded ([#439](https://github.com/kosolabs/sshadow/issues/439)) ([acea8d0](https://github.com/kosolabs/sshadow/commit/acea8d07ad2c017ce4ed60ed19d0c501147d2c9e))
* let each connection customize its ignore files ([#442](https://github.com/kosolabs/sshadow/issues/442)) ([0e9c281](https://github.com/kosolabs/sshadow/commit/0e9c28150ccbc4621d7b93391e1e7df40bd2c4b1))
* log evictions and say "ignore" instead of "skip" and "excluded" ([#440](https://github.com/kosolabs/sshadow/issues/440)) ([f26c731](https://github.com/kosolabs/sshadow/commit/f26c73143deb7ce7c0ab78d67ed0696cb5d069b0))
* log skipped ignored items to the event log ([#434](https://github.com/kosolabs/sshadow/issues/434)) ([0a212e0](https://github.com/kosolabs/sshadow/commit/0a212e00b1a2735472fa7437a177b3207cac4a37))
* only read remote ignore files when they change ([#429](https://github.com/kosolabs/sshadow/issues/429)) ([5193183](https://github.com/kosolabs/sshadow/commit/519318333a693b0f61f0871383301c8d329fee88))
* read ignore files that haven't been downloaded from the server ([#419](https://github.com/kosolabs/sshadow/issues/419)) ([96370b3](https://github.com/kosolabs/sshadow/commit/96370b3a6ea1f2a9d3fed00fc59f6cacc9c24c81))
* retry excluded items when ignore rules change ([#423](https://github.com/kosolabs/sshadow/issues/423)) ([72e51c9](https://github.com/kosolabs/sshadow/commit/72e51c97eb9ffbd989099a27b718560d04f02fd7))
* stop syncing items that become ignored ([#425](https://github.com/kosolabs/sshadow/issues/425)) ([de3fb1f](https://github.com/kosolabs/sshadow/commit/de3fb1f10050655ca3a3f5f3e086ff2e1123217f))
* stop syncing remote changes to items that become ignored ([#424](https://github.com/kosolabs/sshadow/issues/424)) ([05fc66f](https://github.com/kosolabs/sshadow/commit/05fc66f9205fcade53c88b4395dd14eabd09f90a))


### Bug Fixes

* bundle ignore file version from local as well ([#430](https://github.com/kosolabs/sshadow/issues/430)) ([bf5b5e4](https://github.com/kosolabs/sshadow/commit/bf5b5e43f973ebd0ec7eac9f674ebf9072b1e12a))
* create the trash folder when trashing an item that was never uploaded ([#441](https://github.com/kosolabs/sshadow/issues/441)) ([7659974](https://github.com/kosolabs/sshadow/commit/7659974aa1833a78c7fe1425d963e609004c0dea))
* hide ignored items that aren't downloaded on the Mac ([#437](https://github.com/kosolabs/sshadow/issues/437)) ([2f6cf93](https://github.com/kosolabs/sshadow/commit/2f6cf93a867198c04089aefe1ae1f2134f16f905))
* order retryIgnored correct to remove erroneous error ([#436](https://github.com/kosolabs/sshadow/issues/436)) ([078523e](https://github.com/kosolabs/sshadow/commit/078523ee2b837df6642f1a95cf7c08729be57208))
* reconcile remote changes inside folders created locally ([#422](https://github.com/kosolabs/sshadow/issues/422)) ([ca2ef33](https://github.com/kosolabs/sshadow/commit/ca2ef33eb8ed83b8ad0a76482177d8316f02cea8))
* treat an empty sync anchor as 0 instead of crashing ([#438](https://github.com/kosolabs/sshadow/issues/438)) ([982935e](https://github.com/kosolabs/sshadow/commit/982935ea2045de817663c56c08cd9ec8f3c629bd))

## [0.16.5](https://github.com/kosolabs/sshadow/compare/v0.16.4...v0.16.5) (2026-10-17)


### Bug Fixes

* crash when opening the menu on macOS 15 ([#408](https://github.com/kosolabs/sshadow/issues/408)) ([6a69b8e](https://github.com/kosolabs/sshadow/commit/6a69b8e297e3f24bc6fa6a7d203842066a54e2d6))

## [0.16.4](https://github.com/kosolabs/sshadow/compare/v0.16.3...v0.16.4) (2026-10-16)


### Bug Fixes

* put deployment target back to macOS 15 ([#407](https://github.com/kosolabs/sshadow/issues/407)) ([2e97ee1](https://github.com/kosolabs/sshadow/commit/2e97ee1f4fdd33f3c3ab76c375230adf80972d12))
* show correct error when remote path is missing ([#403](https://github.com/kosolabs/sshadow/issues/403)) ([5172506](https://github.com/kosolabs/sshadow/commit/517250676d5e04abac6e19bd0d85fd8654fa58ca))

## [0.16.3](https://github.com/kosolabs/sshadow/compare/v0.16.2...v0.16.3) (2026-10-16)


### Bug Fixes

* clear stale cache after upload ([#396](https://github.com/kosolabs/sshadow/issues/396)) ([7d7b536](https://github.com/kosolabs/sshadow/commit/7d7b536c74755f9e3bfaace85408b17e68852c03))
* retry connecting at launch when the server is unreachable ([#400](https://github.com/kosolabs/sshadow/issues/400)) ([64b68a8](https://github.com/kosolabs/sshadow/commit/64b68a8346addeba92f980ad0e7cc06f7cbcffcc))
* stage uploads and move them into place ([#398](https://github.com/kosolabs/sshadow/issues/398)) ([701a45f](https://github.com/kosolabs/sshadow/commit/701a45f610433d8588219fda5b894e5bd2eeb5e9))

## [0.16.2](https://github.com/kosolabs/sshadow/compare/v0.16.1...v0.16.2) (2026-10-15)


### Bug Fixes

* replace URL handler with notifications to get e2e tests to work ([#393](https://github.com/kosolabs/sshadow/issues/393)) ([aa4bd7d](https://github.com/kosolabs/sshadow/commit/aa4bd7d8f33e0bf70683276a5c495ad2753bd759))

## [0.16.1](https://github.com/kosolabs/sshadow/compare/v0.16.0...v0.16.1) (2026-10-14)


### Bug Fixes

* harden XPCBroker to improve app stability ([#392](https://github.com/kosolabs/sshadow/issues/392)) ([4bec108](https://github.com/kosolabs/sshadow/commit/4bec108025d1ccd8d7c800cfc0d8a6c279c31ad4))
* remove orphaned domains on startup ([#390](https://github.com/kosolabs/sshadow/issues/390)) ([3141c1a](https://github.com/kosolabs/sshadow/commit/3141c1a3f0b6d6eb02f2543deb9a56f973824ce8))
* stop connecting when a profile is disabled or deleted ([#388](https://github.com/kosolabs/sshadow/issues/388)) ([aa763ec](https://github.com/kosolabs/sshadow/commit/aa763ecc5297f1941d1759bf3d739c69d47d2bb0))
* try all resolved addresses before failing to connect ([#386](https://github.com/kosolabs/sshadow/issues/386)) ([bb2f147](https://github.com/kosolabs/sshadow/commit/bb2f14733dd58e29956790c860eb68441d3aacd8))

## [0.16.0](https://github.com/kosolabs/sshadow/compare/v0.15.0...v0.16.0) (2026-10-10)


### Features

* add sshadow:// URL commands and e2e sync tests ([#379](https://github.com/kosolabs/sshadow/issues/379)) ([9e65c8b](https://github.com/kosolabs/sshadow/commit/9e65c8b5bba72773800686244506437ab8fe809e))
* add sshadow://poll and e2e tests for edits, moves and deletes ([#380](https://github.com/kosolabs/sshadow/issues/380)) ([156392e](https://github.com/kosolabs/sshadow/commit/156392e8c1666de39bda51ac1914687e51c448ba))
* sync packages (e.g., .dSYM, .rtfd) as single items ([#378](https://github.com/kosolabs/sshadow/issues/378)) ([cf45781](https://github.com/kosolabs/sshadow/commit/cf45781bc4435f1bf843461833ad4b3047ae9c81))
* upload and download can now work on whole trees ([#377](https://github.com/kosolabs/sshadow/issues/377)) ([45c288f](https://github.com/kosolabs/sshadow/commit/45c288febaaf3395b2b52760820842b189754391))


### Bug Fixes

* derive item content types from filename extensions ([#374](https://github.com/kosolabs/sshadow/issues/374)) ([9801a18](https://github.com/kosolabs/sshadow/commit/9801a180aa589693bbdfaa7e1573f25fa03e3f8d))
* folders should report nil size instead of st_size ([#370](https://github.com/kosolabs/sshadow/issues/370)) ([251a3cc](https://github.com/kosolabs/sshadow/commit/251a3ccf9284225a42ee74037758c7f9c72772f8))
* guard e2e tests behind launch flag ([#381](https://github.com/kosolabs/sshadow/issues/381)) ([67bb72c](https://github.com/kosolabs/sshadow/commit/67bb72c088b3ea8846782561494a5ef5a76b6288))
* race on watch / unwatch and handle unsupported package type ([#373](https://github.com/kosolabs/sshadow/issues/373)) ([de72039](https://github.com/kosolabs/sshadow/commit/de720394828c3515d7c57b89ad6632630b1ba31e))

## [0.15.0](https://github.com/kosolabs/sshadow/compare/v0.14.2...v0.15.0) (2026-09-22)


### Features

* drag a connection to paste its folder path into a terminal ([#366](https://github.com/kosolabs/sshadow/issues/366)) ([32ccdad](https://github.com/kosolabs/sshadow/commit/32ccdad66d5698e3babf634ba4511249d06c8bed))


### Bug Fixes

* dismissing menu bar extra via on macOS 27 ([#364](https://github.com/kosolabs/sshadow/issues/364)) ([82ba6a4](https://github.com/kosolabs/sshadow/commit/82ba6a45146339045455ce2f00fe7d17ceef21f0))
* handle symlink attribute modification and support broken symlinks ([#367](https://github.com/kosolabs/sshadow/issues/367)) ([cbcbd0f](https://github.com/kosolabs/sshadow/commit/cbcbd0fd0b7a707a0a714feff91a0cdc6991c551))

## [0.14.2](https://github.com/kosolabs/sshadow/compare/v0.14.1...v0.14.2) (2026-09-19)


### Bug Fixes

* new warnings surfaced in Xcode 27 ([#362](https://github.com/kosolabs/sshadow/issues/362)) ([68ab787](https://github.com/kosolabs/sshadow/commit/68ab7874de1faca30cf76cf97ceeb8a2c21d5fe8))

## [0.14.1](https://github.com/kosolabs/sshadow/compare/v0.14.0...v0.14.1) (2026-09-15)


### Bug Fixes

* sftpError(.failure) being reported instead of connectionFailed ([#360](https://github.com/kosolabs/sshadow/issues/360)) ([64dd59f](https://github.com/kosolabs/sshadow/commit/64dd59f645c7d21ebf03aa97191cdbcab82ce046))

## [0.14.0](https://github.com/kosolabs/sshadow/compare/v0.13.0...v0.14.0) (2026-09-15)


### Features

* add disconnecting state to prevent interrupting teardown ([#356](https://github.com/kosolabs/sshadow/issues/356)) ([a40628c](https://github.com/kosolabs/sshadow/commit/a40628cc657949f32f0888f4466c65f63a6dad1a))


### Bug Fixes

* remove suspended domain when disabling a paused or failed connection ([#358](https://github.com/kosolabs/sshadow/issues/358)) ([6e91af7](https://github.com/kosolabs/sshadow/commit/6e91af714ce47a888c6d75d92ded3d518c3aa7dc))

## [0.13.0](https://github.com/kosolabs/sshadow/compare/v0.12.0...v0.13.0) (2026-09-05)


### Features

* attach config to events to log connection details, fixes [#337](https://github.com/kosolabs/sshadow/issues/337) ([#349](https://github.com/kosolabs/sshadow/issues/349)) ([e4cf61c](https://github.com/kosolabs/sshadow/commit/e4cf61cdf08857f7554c723cca7edaf0e52f9233))
* enable summary transfers to handle cancelled transfers ([#351](https://github.com/kosolabs/sshadow/issues/351)) ([051d883](https://github.com/kosolabs/sshadow/commit/051d883e7ba42b924803e0c972f421687e9d3343))


### Bug Fixes

* waitUntil to log an issue on timeout and rename to expect(eventually:) ([#355](https://github.com/kosolabs/sshadow/issues/355)) ([5cca61a](https://github.com/kosolabs/sshadow/commit/5cca61a64d80e1bbb0e98d082e23bc28113f3a8d))

## [0.12.0](https://github.com/kosolabs/sshadow/compare/v0.11.1...v0.12.0) (2026-09-03)


### Features

* aggregate transfers into a summary row with scrollable disclosure ([#345](https://github.com/kosolabs/sshadow/issues/345)) ([1f0ad30](https://github.com/kosolabs/sshadow/commit/1f0ad30f3369b9d6051b713c0fde4250dbf64f13))
* restructure event log around severity levels and categories ([#346](https://github.com/kosolabs/sshadow/issues/346)) ([5e3ed1d](https://github.com/kosolabs/sshadow/commit/5e3ed1d0049e12a5cae03f25829657aea879ecd0))
* tighten the rich menu layout and always summarize transfers ([#348](https://github.com/kosolabs/sshadow/issues/348)) ([dc6a6a1](https://github.com/kosolabs/sshadow/commit/dc6a6a1936d87529f3df09f9d48c61112079c4be))


### Bug Fixes

* pausing a connection during a download ([#343](https://github.com/kosolabs/sshadow/issues/343)) ([6e468e7](https://github.com/kosolabs/sshadow/commit/6e468e744ef6e4d72c5b94d8c0f51fbd504db526))

## [0.11.1](https://github.com/kosolabs/sshadow/compare/v0.11.0...v0.11.1) (2026-09-01)


### Bug Fixes

* anchor resetting to zero when session is reconnected ([#341](https://github.com/kosolabs/sshadow/issues/341)) ([5b80e0e](https://github.com/kosolabs/sshadow/commit/5b80e0ea684fbb76871ff1a2a827e95ea8e49e50))

## [0.11.0](https://github.com/kosolabs/sshadow/compare/v0.10.3...v0.11.0) (2026-09-01)


### Features

* add a user visible event log of all remote mutations ([#340](https://github.com/kosolabs/sshadow/issues/340)) ([d6f495c](https://github.com/kosolabs/sshadow/commit/d6f495c189a5242b971abe00df2dc69e82cd27fb))
* events trigger busy indicator ([#338](https://github.com/kosolabs/sshadow/issues/338)) ([dcb3098](https://github.com/kosolabs/sshadow/commit/dcb3098bbdd3b0e2900900e446581a5d8332e684))

## [0.10.3](https://github.com/kosolabs/sshadow/compare/v0.10.2...v0.10.3) (2026-08-28)


### Bug Fixes

* crash when opening domain databases concurrently ([#327](https://github.com/kosolabs/sshadow/issues/327)) ([d91eb85](https://github.com/kosolabs/sshadow/commit/d91eb85fc8ac7e05394bfb3dde8fc55d4019c5f7))
* dropped final progress counts when the XPC connection tears down ([#334](https://github.com/kosolabs/sshadow/issues/334)) ([af6328c](https://github.com/kosolabs/sshadow/commit/af6328c66be6a8edc7d93af3002911c74b84ca1f))
* handle progress cancellation in Session.stream ([#329](https://github.com/kosolabs/sshadow/issues/329)) ([bea1213](https://github.com/kosolabs/sshadow/commit/bea1213315b64e9676f93c9a623433a683b289b0))
* handling of creating a symlink that already exists remotely ([#335](https://github.com/kosolabs/sshadow/issues/335)) ([a466bbc](https://github.com/kosolabs/sshadow/commit/a466bbcf9d295b871a409da1d0ac706486d0b90d))
* improve observability of progress cancellation in XPCProgress ([#330](https://github.com/kosolabs/sshadow/issues/330)) ([3e055cb](https://github.com/kosolabs/sshadow/commit/3e055cbf6f395decf81f1875721c244addea388b))
* leaks caused by failing to init sessions and channels ([#331](https://github.com/kosolabs/sshadow/issues/331)) ([cb4dec6](https://github.com/kosolabs/sshadow/commit/cb4dec6edd4406470f0119e26beeacfcd49b10fe))
* reduce logging of Progress XPC ([#332](https://github.com/kosolabs/sshadow/issues/332)) ([298325a](https://github.com/kosolabs/sshadow/commit/298325a2d80fe1b26f9f200f85fa08b63b28ad87))

## [0.10.2](https://github.com/kosolabs/sshadow/compare/v0.10.1...v0.10.2) (2026-08-25)


### Bug Fixes

* ensure remote poll doesn't run while other operations are outstanding ([#317](https://github.com/kosolabs/sshadow/issues/317)) ([8b5ec4e](https://github.com/kosolabs/sshadow/commit/8b5ec4e57c297fa998a63e7007283a8e2507d9aa))
* mismatched timestamps causing spurious reconcile after uploads ([#320](https://github.com/kosolabs/sshadow/issues/320)) ([43bce49](https://github.com/kosolabs/sshadow/commit/43bce497692d32263630b98806e82612b42d46f6))

## [0.10.1](https://github.com/kosolabs/sshadow/compare/v0.10.0...v0.10.1) (2026-08-24)


### Bug Fixes

* respect the server umask when creating files and directories, fixes [#165](https://github.com/kosolabs/sshadow/issues/165) ([#314](https://github.com/kosolabs/sshadow/issues/314)) ([2c8d084](https://github.com/kosolabs/sshadow/commit/2c8d084ac531bf2eed4ea893bb6cd81bc73bd294))

## [0.10.0](https://github.com/kosolabs/sshadow/compare/v0.9.0...v0.10.0) (2026-08-22)


### Features

* require macOS 26 and centralize deployment target in Config.xcconfig ([#309](https://github.com/kosolabs/sshadow/issues/309)) ([15de875](https://github.com/kosolabs/sshadow/commit/15de8755d5e8d4c41fb9cb39cbd8a92e5108b86e))


### Bug Fixes

* watching and reconciling an individual file ([#311](https://github.com/kosolabs/sshadow/issues/311)) ([7b3ad98](https://github.com/kosolabs/sshadow/commit/7b3ad98fda4fe260e96ff994968ce63541b33395))

## [0.9.0](https://github.com/kosolabs/sshadow/compare/v0.8.1...v0.9.0) (2026-08-21)


### Features

* optimize polling frequency with idle detection ([#308](https://github.com/kosolabs/sshadow/issues/308)) ([ca06b97](https://github.com/kosolabs/sshadow/commit/ca06b979c685bc364888a5391385e1f84adc6370))
* poll watched folders every second between full polls ([#306](https://github.com/kosolabs/sshadow/issues/306)) ([00a9d82](https://github.com/kosolabs/sshadow/commit/00a9d820ef5f8d9eff051273e0df9dc8bef405b9))

## [0.8.1](https://github.com/kosolabs/sshadow/compare/v0.8.0...v0.8.1) (2026-08-20)


### Bug Fixes

* invalidate cached file content when reconcile detects remote changes ([#304](https://github.com/kosolabs/sshadow/issues/304)) ([ea56ee7](https://github.com/kosolabs/sshadow/commit/ea56ee7f298d9ae88d98a4a72fbcbade9f29240f))

## [0.8.0](https://github.com/kosolabs/sshadow/compare/v0.7.0...v0.8.0) (2026-08-19)


### Features

* add interactive connection status controls to profile UI ([#299](https://github.com/kosolabs/sshadow/issues/299)) ([1e332a8](https://github.com/kosolabs/sshadow/commit/1e332a83ba2a4e80c6cb2b5e2fe8a0935262bfe8))
* allow evicting downloaded items ([#301](https://github.com/kosolabs/sshadow/issues/301)) ([cfbca6d](https://github.com/kosolabs/sshadow/commit/cfbca6d240cbe4cad0227022dbee52aa504f2814))


### Bug Fixes

* refresh stale content on remote updates via real itemVersion ([#302](https://github.com/kosolabs/sshadow/issues/302)) ([f88037f](https://github.com/kosolabs/sshadow/commit/f88037f499d24fc9d4af03cdd0c98a4529cf3973))

## [0.7.0](https://github.com/kosolabs/sshadow/compare/v0.6.0...v0.7.0) (2026-08-19)


### Features

* go offline on permanent reconnect failures ([#296](https://github.com/kosolabs/sshadow/issues/296)) ([6f24faa](https://github.com/kosolabs/sshadow/commit/6f24faacc5992a1416d7dec282efa3c5167f9df5))
* validate private keys and unify connection validation errors ([#298](https://github.com/kosolabs/sshadow/issues/298)) ([8d4d241](https://github.com/kosolabs/sshadow/commit/8d4d2413104e5419d24c990d388956e33bebb594))

## [0.6.0](https://github.com/kosolabs/sshadow/compare/v0.5.1...v0.6.0) (2026-08-18)


### Features

* pause a connection without destroying the domain ([#290](https://github.com/kosolabs/sshadow/issues/290)) ([4884903](https://github.com/kosolabs/sshadow/commit/488490376bff51c64c753012fd0f0c2293607317))
* surface live connection status in the UI ([#295](https://github.com/kosolabs/sshadow/issues/295)) ([bd95dfe](https://github.com/kosolabs/sshadow/commit/bd95dfe249ad696e1f28190aed66d6d86a811072))


### Bug Fixes

* reconnect only after a lost connection ([#291](https://github.com/kosolabs/sshadow/issues/291)) ([4dc0518](https://github.com/kosolabs/sshadow/commit/4dc05183c0ce9dfd145df29aa72e83830b4dc36b))
* session state transitions between offline and online ([#281](https://github.com/kosolabs/sshadow/issues/281)) ([4c055aa](https://github.com/kosolabs/sshadow/commit/4c055aa0d40d03a5e8dc342e34bf52cb9b3517f9))

## [0.5.1](https://github.com/kosolabs/sshadow/compare/v0.5.0...v0.5.1) (2026-08-06)


### Bug Fixes

* bring windows to front when opening ([#280](https://github.com/kosolabs/sshadow/issues/280)) ([c7f111e](https://github.com/kosolabs/sshadow/commit/c7f111e23f457d067a1133c861294248e5e7d020))
* refactor settings to be resizable ([#278](https://github.com/kosolabs/sshadow/issues/278)) ([5da357e](https://github.com/kosolabs/sshadow/commit/5da357e547acf9326470c0a8115e15f527bec160))

## [0.5.0](https://github.com/kosolabs/sshadow/compare/v0.4.0...v0.5.0) (2026-08-06)


### Features

* reconnect with exponential backoff of transient disconnects ([#256](https://github.com/kosolabs/sshadow/issues/256)) ([0c6a17e](https://github.com/kosolabs/sshadow/commit/0c6a17e5b3cccbf694ca78727338921d5b00a80a))
* show server unreachable message in finder when ssh is disconnected ([#259](https://github.com/kosolabs/sshadow/issues/259)) ([23bc9a9](https://github.com/kosolabs/sshadow/commit/23bc9a97c56ce53e732d65c4b8a20768aa27e871))


### Bug Fixes

* misleading error message when auth fails ([#268](https://github.com/kosolabs/sshadow/issues/268)) ([ed142b4](https://github.com/kosolabs/sshadow/commit/ed142b457cdac7631db4399394bfd792d7877544))
* show app icon when any SSHadow window is open ([#267](https://github.com/kosolabs/sshadow/issues/267)) ([0dd622f](https://github.com/kosolabs/sshadow/commit/0dd622f022402b4de12589a3602cad584f65128c))

## [0.4.0](https://github.com/kosolabs/sshadow/compare/v0.3.0...v0.4.0) (2026-07-25)


### Features

* add ability to create and delete a folder ([#39](https://github.com/kosolabs/sshadow/issues/39)) ([38a2250](https://github.com/kosolabs/sshadow/commit/38a2250192ea74fbe631e846e21bfbe219ba9391))
* add about dialog with computed Build number ([#211](https://github.com/kosolabs/sshadow/issues/211)) ([88c4ec7](https://github.com/kosolabs/sshadow/commit/88c4ec7d1e324fef14baf4db0bee7e759d0b1b32))
* add display name and make list view beautiful ([#9](https://github.com/kosolabs/sshadow/issues/9)) ([a121813](https://github.com/kosolabs/sshadow/commit/a121813d1bb7fdebd6ecfaf3fd5e5d8274cd520d))
* add enable / disable toggle ([#11](https://github.com/kosolabs/sshadow/issues/11)) ([c2eaf7f](https://github.com/kosolabs/sshadow/commit/c2eaf7f17ac5bb7527e6e8ea876be03bdfcc3c6b))
* add error logging for agent client proxy connection ([#96](https://github.com/kosolabs/sshadow/issues/96)) ([4fc70e2](https://github.com/kosolabs/sshadow/commit/4fc70e25431f089a717c8144b84c58c4d3e38fb9))
* add function to compute path of item id ([#72](https://github.com/kosolabs/sshadow/issues/72)) ([9a34025](https://github.com/kosolabs/sshadow/commit/9a3402516dadbea5e6cde3d5550e4d817c3173e8))
* add function to fetch item by parentId and name ([#70](https://github.com/kosolabs/sshadow/issues/70)) ([09fba74](https://github.com/kosolabs/sshadow/commit/09fba7403771d58e7eae76e3d481733bddfc8f01))
* add function to recursively remove a directory ([#65](https://github.com/kosolabs/sshadow/issues/65)) ([597d32c](https://github.com/kosolabs/sshadow/commit/597d32c352b18fc8eba895aecad99772a8aa628d))
* add prefetch buffer to enable stutter free streaming ([#129](https://github.com/kosolabs/sshadow/issues/129)) ([ed8ea9d](https://github.com/kosolabs/sshadow/commit/ed8ea9d9a1c2206fc7e3b6a2eeef0a96bb456561))
* add support for creating symlinks ([#140](https://github.com/kosolabs/sshadow/issues/140)) ([4ae1694](https://github.com/kosolabs/sshadow/commit/4ae169461a75dae918d72db25021db6481f6c0de))
* add support for editing files ([#48](https://github.com/kosolabs/sshadow/issues/48)) ([6a2979a](https://github.com/kosolabs/sshadow/commit/6a2979a1cd71990d2b1302f36211f98b6ba3eafa))
* add support for moving and renaming files ([#43](https://github.com/kosolabs/sshadow/issues/43)) ([8cc2eef](https://github.com/kosolabs/sshadow/commit/8cc2eef3b30b9b8b095e7f78ca072535cbfbc964))
* add support for private key authentication ([#8](https://github.com/kosolabs/sshadow/issues/8)) ([b658ed9](https://github.com/kosolabs/sshadow/commit/b658ed931593327d55644ec99801940832ce35a9))
* add support for reconciling new files and changed subfolders ([#193](https://github.com/kosolabs/sshadow/issues/193)) ([45903a0](https://github.com/kosolabs/sshadow/commit/45903a0c6968cffce4318bb2215edf0636508580))
* add support for setting modify time ([#45](https://github.com/kosolabs/sshadow/issues/45)) ([564009c](https://github.com/kosolabs/sshadow/commit/564009cfbb6cc8ef334310ed03abafed57f35d55))
* add support for tracking chunks ([#77](https://github.com/kosolabs/sshadow/issues/77)) ([44d5ecf](https://github.com/kosolabs/sshadow/commit/44d5ecf5edd489856ad93d94a3f3bc346e54e431))
* add support for trashing files ([#63](https://github.com/kosolabs/sshadow/issues/63)) ([130aafa](https://github.com/kosolabs/sshadow/commit/130aafa80d6d7488acfc5769824e91169998ab55))
* add support for updating access time ([#47](https://github.com/kosolabs/sshadow/issues/47)) ([a103deb](https://github.com/kosolabs/sshadow/commit/a103debe5ffe5a84cf8f37515a4b69c628d95ce7))
* add support to manually poll for changes ([#199](https://github.com/kosolabs/sshadow/issues/199)) ([952b872](https://github.com/kosolabs/sshadow/commit/952b87217f2747b2bf3afa4bb3401448fd12e39b))
* add transfer progress to main menu ([#207](https://github.com/kosolabs/sshadow/issues/207)) ([2091ebe](https://github.com/kosolabs/sshadow/commit/2091ebebd6c1222970ad80929dedff670d7e6cd9))
* app icon ([#3](https://github.com/kosolabs/sshadow/issues/3)) ([fbebad7](https://github.com/kosolabs/sshadow/commit/fbebad7fe595674d2b37e5acc6042ea68df781ac))
* bootstrap NSXPC connection ([#223](https://github.com/kosolabs/sshadow/issues/223)) ([b518700](https://github.com/kosolabs/sshadow/commit/b518700c09494cb6d56050aff2d629b78ffde63c))
* browse folders working ([#24](https://github.com/kosolabs/sshadow/issues/24)) ([a2215a9](https://github.com/kosolabs/sshadow/commit/a2215a9a634b27fa50429074f190b96ae6e1f5d0))
* cache the entire Item as ItemModel ([#177](https://github.com/kosolabs/sshadow/issues/177)) ([3f5cedc](https://github.com/kosolabs/sshadow/commit/3f5cedca1ed42d905cc26d95aef38d66104249cb))
* connection config with working tester ([5f5d39b](https://github.com/kosolabs/sshadow/commit/5f5d39b1ae07493a87c5e7daa6576478e4f813a1))
* create / destroy SSHadowDB on enable / disable ([#69](https://github.com/kosolabs/sshadow/issues/69)) ([4b883b2](https://github.com/kosolabs/sshadow/commit/4b883b25bc6d7a6f8dddbb84706fffd39079d58c))
* custom animated icons when busy, fixes [#149](https://github.com/kosolabs/sshadow/issues/149) ([#208](https://github.com/kosolabs/sshadow/issues/208)) ([3bd52df](https://github.com/kosolabs/sshadow/commit/3bd52dfd03d4481b351027056d784f281bcc9e08))
* enable compatibility with macOS 15.0 and do CI in GitHub actions ([#44](https://github.com/kosolabs/sshadow/issues/44)) ([57961ed](https://github.com/kosolabs/sshadow/commit/57961ed91a75ce3ebaca78f7c131d9b3795e9fda))
* enable file provider ([#13](https://github.com/kosolabs/sshadow/issues/13)) ([9d23d6c](https://github.com/kosolabs/sshadow/commit/9d23d6c3db4000791f289d9fd8e77ba3960ec402))
* enable keychain to be used by group ([#21](https://github.com/kosolabs/sshadow/issues/21)) ([6b4f780](https://github.com/kosolabs/sshadow/commit/6b4f780d45581cda4d1e3793e202c2469fb04064))
* file sizes and modified time ([#25](https://github.com/kosolabs/sshadow/issues/25)) ([a179d81](https://github.com/kosolabs/sshadow/commit/a179d811b6d7c84cebfeaa458c3d8ea926f42320))
* finish reconcile functionality ([#196](https://github.com/kosolabs/sshadow/issues/196)) ([01f2622](https://github.com/kosolabs/sshadow/commit/01f262226addde0802fa844a053f0e99f328e6b6))
* implement fetch contents ([#31](https://github.com/kosolabs/sshadow/issues/31)) ([b076376](https://github.com/kosolabs/sshadow/commit/b07637640f52b93b4e9bfed1c97625ead9f0643b))
* implement speedometer and log throughput ([#62](https://github.com/kosolabs/sshadow/issues/62)) ([1aac332](https://github.com/kosolabs/sshadow/commit/1aac3320b7044e5cf9976efbf942aeb012d43f93))
* improve logging ([#75](https://github.com/kosolabs/sshadow/issues/75)) ([cd423e3](https://github.com/kosolabs/sshadow/commit/cd423e3cdfe8687c5cce8cc69ff1d05f532e8179))
* improve logging with call site information ([#50](https://github.com/kosolabs/sshadow/issues/50)) ([a29fc8b](https://github.com/kosolabs/sshadow/commit/a29fc8b7c7fbbbc20b3a4ec2bf2286d2d94f75c7))
* initial implementation of SSHItem persistence ([#68](https://github.com/kosolabs/sshadow/issues/68)) ([6ab33d7](https://github.com/kosolabs/sshadow/commit/6ab33d733a61565051d1338d358876c0c4edc160))
* initial version of fetch partial working ([#61](https://github.com/kosolabs/sshadow/issues/61)) ([297b46a](https://github.com/kosolabs/sshadow/commit/297b46a733e6d15ac7758f560a482abd88e00aa6))
* initial working enumeration ([#20](https://github.com/kosolabs/sshadow/issues/20)) ([84c3fbb](https://github.com/kosolabs/sshadow/commit/84c3fbbbb7dbe7784fc3e48f71ee53f05d77590c))
* initialize file provider module ([#5](https://github.com/kosolabs/sshadow/issues/5)) ([ba7dbf4](https://github.com/kosolabs/sshadow/commit/ba7dbf4f595224e0dcbb93c63c6acaae9efedcb6))
* introduce .sshadow/trash as the folder holding trashed data ([3d2229e](https://github.com/kosolabs/sshadow/commit/3d2229ef087fbe82ddd13d8f4a263bffeac50b1a))
* introduce .sshadow/trash as the folder holding trashed data, fixes [#161](https://github.com/kosolabs/sshadow/issues/161) ([#166](https://github.com/kosolabs/sshadow/issues/166)) ([3d2229e](https://github.com/kosolabs/sshadow/commit/3d2229ef087fbe82ddd13d8f4a263bffeac50b1a))
* introduce xpc service agent to handle background tasks ([#83](https://github.com/kosolabs/sshadow/issues/83)) ([cec3f26](https://github.com/kosolabs/sshadow/commit/cec3f26125ab9a82422511281fc9500a97f85e27))
* make symlinks non-nullable, fixes [#179](https://github.com/kosolabs/sshadow/issues/179) ([#181](https://github.com/kosolabs/sshadow/issues/181)) ([5356796](https://github.com/kosolabs/sshadow/commit/53567965fd67b702a878c91dbefce62f08f51fe7))
* menu shows rich toggles for profiles and opens finder on click, fixes [#150](https://github.com/kosolabs/sshadow/issues/150) ([#163](https://github.com/kosolabs/sshadow/issues/163)) ([250ae4f](https://github.com/kosolabs/sshadow/commit/250ae4f8bfc9dbf9a1069c8adc4cebaedbc91bce))
* migrate all IDs to SSHadowDB ([#73](https://github.com/kosolabs/sshadow/issues/73)) ([fc01b2a](https://github.com/kosolabs/sshadow/commit/fc01b2ad6eb42c723b66ccd30588fdc4e264c9d4))
* push cache down to session ([#79](https://github.com/kosolabs/sshadow/issues/79)) ([b534d53](https://github.com/kosolabs/sshadow/commit/b534d53df375eb9125f1812a8f7f834d055d201f))
* reconcile creation of new files ([#191](https://github.com/kosolabs/sshadow/issues/191)) ([653d637](https://github.com/kosolabs/sshadow/commit/653d6376a118ade062e6510bfd060cb2b508c5d9))
* reconfigure as a menubar app ([#137](https://github.com/kosolabs/sshadow/issues/137)) ([fe7c6c2](https://github.com/kosolabs/sshadow/commit/fe7c6c25973782118cd431df87c52fe8f4a6f4d5))
* seed the db with root, trash, and working set ([#71](https://github.com/kosolabs/sshadow/issues/71)) ([dfd2fc9](https://github.com/kosolabs/sshadow/commit/dfd2fc9bce22eb9d9641532bc0ac1c086eba5df5))
* show warning in finder when app is not running, fixes [#152](https://github.com/kosolabs/sshadow/issues/152) ([#160](https://github.com/kosolabs/sshadow/issues/160)) ([2b7e34d](https://github.com/kosolabs/sshadow/commit/2b7e34dbd85a130395c651862078805c6752ca6f))
* support deleting files ([#40](https://github.com/kosolabs/sshadow/issues/40)) ([d138823](https://github.com/kosolabs/sshadow/commit/d138823b08401b41295209ce29cf97d0fb50b2e4))
* support representation and reading of symlinks ([#139](https://github.com/kosolabs/sshadow/issues/139)) ([369ea2e](https://github.com/kosolabs/sshadow/commit/369ea2e7dcb8075ef9e486287c4be4a7e5013467))
* support uploading files ([#41](https://github.com/kosolabs/sshadow/issues/41)) ([80e8d1e](https://github.com/kosolabs/sshadow/commit/80e8d1e83ca51a3c3c3a8262494208b7e45cc4e4))
* test connection when extension mounts ([#18](https://github.com/kosolabs/sshadow/issues/18)) ([8a68502](https://github.com/kosolabs/sshadow/commit/8a68502ccca79e3c957c518f4130055b8f7689ae))
* use cloud drive icon in finder ([#136](https://github.com/kosolabs/sshadow/issues/136)) ([d82844e](https://github.com/kosolabs/sshadow/commit/d82844efa2d4fdf0db1e5885957269027e89ba3e))
* wire up fetch partial to the chunk cache ([#78](https://github.com/kosolabs/sshadow/issues/78)) ([672857a](https://github.com/kosolabs/sshadow/commit/672857a2e144287c11a423b4fe2daef818198d7d))
* wire-up connection config to file provider extension ([#17](https://github.com/kosolabs/sshadow/issues/17)) ([337f4b7](https://github.com/kosolabs/sshadow/commit/337f4b7fb02d7a173ed335d375529012b730d675))
* wire-up manual polling to change enumeration ([#200](https://github.com/kosolabs/sshadow/issues/200)) ([c4f5ff2](https://github.com/kosolabs/sshadow/commit/c4f5ff27df86d3363f068bb9c217faf6b6642fc8))
* wire-up periodic polling, fixes [#144](https://github.com/kosolabs/sshadow/issues/144) ([#201](https://github.com/kosolabs/sshadow/issues/201)) ([9fc22fa](https://github.com/kosolabs/sshadow/commit/9fc22faaa23558bb1ee9b8dd277e714289bee68b))
* working connection configs ([#1](https://github.com/kosolabs/sshadow/issues/1)) ([8e5b2da](https://github.com/kosolabs/sshadow/commit/8e5b2da05a40ac08b9ead83322ca90e4a7133ed9))


### Bug Fixes

* add build number output artifact ([#217](https://github.com/kosolabs/sshadow/issues/217)) ([6a9c92a](https://github.com/kosolabs/sshadow/commit/6a9c92a714cc3b28b66f924972189349935d8fca))
* agent download and add tests ([#103](https://github.com/kosolabs/sshadow/issues/103)) ([3e32764](https://github.com/kosolabs/sshadow/commit/3e32764771e950a62873a6a29ec084342860e7a4))
* build and notarize now succeeds locally via `just dmg` ([#216](https://github.com/kosolabs/sshadow/issues/216)) ([8af41fe](https://github.com/kosolabs/sshadow/commit/8af41fe3a90119614e9bfe54906cb79cd4ff0c78))
* change version to 0.1 since '-alpha' causes Xcode cloud build to fail ([#240](https://github.com/kosolabs/sshadow/issues/240)) ([99f76c7](https://github.com/kosolabs/sshadow/commit/99f76c7535300a2d69d14a07d0cff42d12b92912))
* convert xpc service to mach service so that extension can use it ([#97](https://github.com/kosolabs/sshadow/issues/97)) ([8ac36c7](https://github.com/kosolabs/sshadow/commit/8ac36c7ece40432abdb3a646aaafd57c19b6f045))
* create time falls back to modify time [#145](https://github.com/kosolabs/sshadow/issues/145) ([ce41923](https://github.com/kosolabs/sshadow/commit/ce41923f50e6f4fbc206d22579462dfed0ee800b))
* create time falls back to modify time fixes [#145](https://github.com/kosolabs/sshadow/issues/145) ([#155](https://github.com/kosolabs/sshadow/issues/155)) ([ce41923](https://github.com/kosolabs/sshadow/commit/ce41923f50e6f4fbc206d22579462dfed0ee800b))
* deletion of folders ([#66](https://github.com/kosolabs/sshadow/issues/66)) ([b7942fc](https://github.com/kosolabs/sshadow/commit/b7942fc7aea3f0ae772703a54088c661345b3457))
* disable editing of settings when config is enabled, fixes [#162](https://github.com/kosolabs/sshadow/issues/162) ([#245](https://github.com/kosolabs/sshadow/issues/245)) ([6fd75f3](https://github.com/kosolabs/sshadow/commit/6fd75f3e3ca300335ce18c8a85138eaf62325bab))
* disable profile before deleting ([#28](https://github.com/kosolabs/sshadow/issues/28)) ([9e8d583](https://github.com/kosolabs/sshadow/commit/9e8d583eb4b9d280f563100bc73ecb53f6576641))
* don't resolve symlinks on list fixes [#146](https://github.com/kosolabs/sshadow/issues/146) ([#156](https://github.com/kosolabs/sshadow/issues/156)) ([24b45d2](https://github.com/kosolabs/sshadow/commit/24b45d221ab6b2a1f79a19bbf82d4ff986e05f25))
* ensure consistent marketing version across targets ([#242](https://github.com/kosolabs/sshadow/issues/242)) ([430de67](https://github.com/kosolabs/sshadow/commit/430de671b412dcc0b7b094540b086a2701cad50b))
* ensure crash on failure to create XPCListener ([#220](https://github.com/kosolabs/sshadow/issues/220)) ([2f20ec2](https://github.com/kosolabs/sshadow/commit/2f20ec276a13036d74741bbf1cc3d10c955b90c9))
* ensure progress is correctly updated ([#56](https://github.com/kosolabs/sshadow/issues/56)) ([0c6c8f3](https://github.com/kosolabs/sshadow/commit/0c6c8f3b902638931698a4873db2ef013180a786))
* file provider ([#14](https://github.com/kosolabs/sshadow/issues/14)) ([28d21a2](https://github.com/kosolabs/sshadow/commit/28d21a240b981b3e7bf856135c9f44e290d4eeb9))
* file provider name ([#15](https://github.com/kosolabs/sshadow/issues/15)) ([ba075bb](https://github.com/kosolabs/sshadow/commit/ba075bb1e1012f6f69b7fc0df3130787f805281c))
* improve handling of connection failures and invalid private keys ([#135](https://github.com/kosolabs/sshadow/issues/135)) ([c61a4c7](https://github.com/kosolabs/sshadow/commit/c61a4c7861e7da61b81431c47183c2342ba5ff4e))
* improve handling of failed ssh connections ([#131](https://github.com/kosolabs/sshadow/issues/131)) ([90fd7b6](https://github.com/kosolabs/sshadow/commit/90fd7b63f1b1abb7e6d95e688b8a8cf5b1ac18a7))
* improve logging and progress handling ([#64](https://github.com/kosolabs/sshadow/issues/64)) ([184ec5e](https://github.com/kosolabs/sshadow/commit/184ec5e2e1bba8f0c8d2ef547d85687d7ebdf1ec))
* leaked password / passphrase on delete ([#12](https://github.com/kosolabs/sshadow/issues/12)) ([8dff00d](https://github.com/kosolabs/sshadow/commit/8dff00d2719bf78d92e1de79c9023bd88f426ff2))
* make enable() do the connection test and throw on error ([#16](https://github.com/kosolabs/sshadow/issues/16)) ([cb624b0](https://github.com/kosolabs/sshadow/commit/cb624b0c397c69c0276a8cb99561606b3e59854b))
* make icon text white ([#4](https://github.com/kosolabs/sshadow/issues/4)) ([cfbfe80](https://github.com/kosolabs/sshadow/commit/cfbfe80d9c9216673add2463705c22b62d1b3c5f))
* make XPC handshake reliable with auto retries, fixes [#232](https://github.com/kosolabs/sshadow/issues/232) ([#247](https://github.com/kosolabs/sshadow/issues/247)) ([3f5b7c6](https://github.com/kosolabs/sshadow/commit/3f5b7c65f7c66cf5159e92e678540177f3dd2a39))
* more tweaks to progress ([#57](https://github.com/kosolabs/sshadow/issues/57)) ([514d239](https://github.com/kosolabs/sshadow/commit/514d23920a52cf259f8ce661ec3249884e946a03))
* move password from SwiftData to Keychain ([#7](https://github.com/kosolabs/sshadow/issues/7)) ([f5a0525](https://github.com/kosolabs/sshadow/commit/f5a0525e1613d77771558ce995eff336009a8fa4))
* moving and rename file behavior ([#74](https://github.com/kosolabs/sshadow/issues/74)) ([8f9710c](https://github.com/kosolabs/sshadow/commit/8f9710c079eadbda3a4d5305c3d0f5ed9f4a9571))
* names of tests ([#198](https://github.com/kosolabs/sshadow/issues/198)) ([4f749e6](https://github.com/kosolabs/sshadow/commit/4f749e6da9e749da0b7408b1d0bd2180ca2b47a5))
* put version number back to 1.0 ([#218](https://github.com/kosolabs/sshadow/issues/218)) ([2e4b61c](https://github.com/kosolabs/sshadow/commit/2e4b61c820b6abc6c12d53beeb501e0d6965ebd2))
* remove sensitive data from domain.userInfo ([#22](https://github.com/kosolabs/sshadow/issues/22)) ([9f6bb42](https://github.com/kosolabs/sshadow/commit/9f6bb423ace8557e1bcf2e330e3f9db7d56c4304))
* remove unnecessary print ([532d3c0](https://github.com/kosolabs/sshadow/commit/532d3c06bdf9186496fdb045116dafa11c7dd812))
* reporting of filesystem permissions ([#142](https://github.com/kosolabs/sshadow/issues/142)) ([86fbd62](https://github.com/kosolabs/sshadow/commit/86fbd6221d8fb824addb2d66731c3ddc36cb1c18))
* reset and unregister scripts ([#233](https://github.com/kosolabs/sshadow/issues/233)) ([5a9efca](https://github.com/kosolabs/sshadow/commit/5a9efca5368eddca4c481f85e7aec7de3bcf44d4))
* security scopes reading from private key after a reboot ([#132](https://github.com/kosolabs/sshadow/issues/132)) ([492db39](https://github.com/kosolabs/sshadow/commit/492db39c86b9624326f682c9748881e522cd1ac0))
* setting permissions and add tests ([#58](https://github.com/kosolabs/sshadow/issues/58)) ([e955754](https://github.com/kosolabs/sshadow/commit/e9557548296c04bd06bf51f46bf5ce9d384b40d6))
* transfer of zero-length files ([#138](https://github.com/kosolabs/sshadow/issues/138)) ([40a3c44](https://github.com/kosolabs/sshadow/commit/40a3c44daa06087510d0da1ce0a8e14ea6cbc60b))
* try to get notarized version to work locally by resetting ([#219](https://github.com/kosolabs/sshadow/issues/219)) ([c419f43](https://github.com/kosolabs/sshadow/commit/c419f43d3a2702f5c529de409cfa315bbb75921a))
* unit tests generating files in group container, fixes [#158](https://github.com/kosolabs/sshadow/issues/158) ([#159](https://github.com/kosolabs/sshadow/issues/159)) ([0cd41a9](https://github.com/kosolabs/sshadow/commit/0cd41a97406e8de4d36269c4e2e990a1b2772f27))
* update Session to keep DomainDB in sync ([#186](https://github.com/kosolabs/sshadow/issues/186)) ([329ca98](https://github.com/kosolabs/sshadow/commit/329ca981314f52d4f8995e7f4b5838bb51947a13))
