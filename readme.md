# Finding a reasonable solution for development environment sandboxing

The fact that most development workflows just expect you to install unaudited packages to your host systems pisses me off. Yes, the same host system that keeps your cookies, passwords and private files. It isn't a theoretical threat \- every other week or so it seems there is a supply chain attack being discovered, that targets personal devices of a developer. Antiviruses cannot provide a meaningful counter measure to custom written or AI-produced malware, that's becoming more and more prevalent. There aren't any signatures you can trigger detection off of when what your package manager gets installed is a first and only sample of said malware. To add insult to injury, having an active antivirus often prevents normal development work by blocking legit resources access attempts. That said, there are multiple ways of putting a barrier between your private data and things you pull from GitHub.

Please keep in mind that this project isn’t production-ready software. Things might break or simply not work as expected.

## Containerized workspace + IDE

At the time of me poking at this topic, devocontainers have already existed for some time. Its user experience however depends a lot on a specific IDE being used. As of writing this only VS Code fully supports devcontainer lifecycle management and live reloads. On top of that, having containers constantly rebuilt every time a package has to be added introduces a lot of overhead. The fact that VS Code is written with Electron and is slow as balls doesn’t help either. One more undesired side effect is the IDE still having full system access while being susceptible to any number of hook scripts potentially residing in a repository.

Considering all of the above a decision to try containerising the whole IDE comes up naturally. Surprisingly for some, having an IDE to run in a container isn’t at all hard to get. What is a huge obstacle to overcome is the very nature of OCI containers. Containers do have to be rebuilt in order to update or add system software (think of a project requiring libwebp). Rootless containers also aren’t permitted to mess around with networks (as in setting up a Wireguard device or binding to a privileged port). Managing workspace configurations with all the scripts needed on top of that is about as fun as trying to get from Cologne to Berlin using regional trains only. A glaring security hole worth addressing is the fact that hosts X11 and Wayland sockets need to be mounted in order for an IDE to render its interface. Finally, containers still have to rely on the host’s kernel, therefore any malware discovering a vulnerability in the Linux kernel could get a straight shot to the host. The word “could” does do a lot of heavy lifting as not every kernel API is exposed to containers, still it’s a point worth keeping a note of.

## Flatpak sandbox

After looking at it one more time it turned out that flatpak does in fact provide a reasonable degree of filesystem isolation. That is, most packages come with an extremely wide set of permissions. Adjusting the permissions however results in a pretty decent barrier between potentially malicious code and the host system. This however neither provides project or workspace isolation nor protects hosts kernel from zero day local privilege escalation attacks.

What it does provide is a pretty easy kind of “just set and forget it” security measures aimed at “shit happens” scenarios. Such scenarios are limited to dependency injection and supply chain attacks which typically drop low-effort info stealers and other stuff of script kiddy variety. Such a security measure should be good enough for working of trusted projects but don’t expect it to be an ultimate solution for all cases and purposes.

## Firecracker microvm

Now, that’s security. It is pretty good. What’s not so good is firecracker only supporting network access via a TAP adapter, which prompts you to configure host networking, IP forwarding and all sorts of shit you don’t actually need most of the time. A nice side effect of this is every VM appearing as a device on the local network. However the downside of that is a need for either a whole bunch of scripts requiring root or an orchestration service.

## QEMU microvm

In contrast to firecracker QEMU appears to be a more handy solution supporting SLIRP, multiple architectures and all sorts of other options. If a VM needs to appear as a local device \- it can be done, otherwise it stays completely isolated from the host’s networking stack.

To be completed.
