use Object::Pad qw(:experimental(:all));

package App::BS;

use Const::Fast;
$VERSION = '0.02_03';

class App::BS;    #: does(App::BS::Common);

use utf8;
use v5.44;

use TOML::Tiny 'from_toml';
use Const::Fast;
use Const::Fast::Exporter;
use Syntax::Keyword::Try;

const our $defaultconfig_inline => <<'...';
#
# Default/Test Configuration Schema
#

[global]
 root = "/bs"
 user = "pennyci"
 group = "bs"

[target.x86_64_v3]
 carch = "x86_64_v3"
 march = "$carch"

[targets.x86_64-ivybridge]
 carch = "x86_64"
 march = "ivybridge"

[pkgbuild]
foo = "bar"

[repo.universe]
 siglevel = [ 'DatabaseOptional', 'PackageTrustedOnly' ]
 server = [ "https://repo.cincotuf.lan", "http://cincotuf.lan:8181"
            "http://pi4u2.lan:8181" ]
 ssl = {}
...

__END__


=encoding utf8

=head1 NAME

App::BS - Build system for PKGBUILD based Linux distributions

=head1 SYNOPSIS

Using in your own script :

package autobuild;

    use v5.44;
    use App::BS qw'$sync';
    
    router :under('basicauth') {
    POST '/nvhook/:pkg' => 
    }
    
    our $upgrade_pkgtree = sub($pkg, :$ver, :$upload, %param) { 
    my $req = $self->tx->req;
    
    my $pkglist = $sync->update->query('^nvidia-'
        , field   => [qw'base']
        , depends => { recurse => 1, reverse => 0}
    );
    
    my @pkgfile = await $pkglist->build_tree;
    
    if($upload) {
        my $userconf = $self->tx->user->config;
        my $ul_param = $userconf->opt('upload', upload => $upload);
        
        foreach my $file (@pkgfile) {
        $ua->post($$ul_param{uri}
                , multipart => 1
                , header => [ $ua->basicauth{ $ul_param->@[qw'user pass'] } ]
                , upload => $file
                , repo => $$ul_param{repo});
                
        if ($ua->status != 200) {
            $retry++;
            next if $retry > $self->config->{max_retry};
            redo
        }
        }
    }
    }
    
    
    $pkglist->build_tree;

Update and rebuild your entire toolchain recursively. This is expected to
perform each operation such that the conditions outlined in 
L<Arch Linux Developer Wiki's Toolchain
maintanence|https://wiki.archlinux.org/title/DeveloperWiki:Toolchain\_maintena
nce> are properly satisfied:

    $ pkgbuild -r glibc gcc llvm clang lld rustc go
    ▶ Called with --recurse. Resolving entire package tree...
    
    :: glibc 2.44+r24+g16be1518495f-1 -> 2.44+r50+g1848099f063e-1
    ▷ Upgrade requires rebuild of reverse dependencies: binutils, gcc
    Adding gcc, libc, binutils second-pass build into the queue
    
    ===============================================================================
    
    ▷ Build Manifest:
    iana-etc filesystem pambase tzdata libisl glibc binutils gcc glibc binutils
    gcc clang audit systemd compiler-rt libcap coreutils ca-certificates curl pam
    acl xz elfutils binutils glibc zlib-ng zlib lmdb libxcrypt lib32-libxcrypt
    libunistring libidn2 libtasn1 libnghttp3 libnghttp2 libffi json-c jansson
    brotli bash libgpg-error libgcrypt keyutils bzip2 lz4 zstd gmp nettle mpfr
    libmpc ncurses lib32-ncurses readline sqlite gdbm libedit icu db5.3 perl
    openssl libssh2 libevent libverto linux-api-headers leancrypto libxml2 llvm lld
    libpsl p11-kit libcap-ng util-linux gnutls findutils libngtcp2 e2fsprogs krb5
    libtirpc libnsl libsasl openldap attr go nss
    
    ===============================================================================
    
    ▷ Initializing local root: /bs/chroot/root -> /bs/chroot/buildpkg-glibc+ 　  ⭕️
    84-1790894431459436...
    
    ▷ Building glibc 2.44+r50+g1848099f063e-1                 (00:00:00 elapsed) ⌛️
    
    ...
    
    :: Succesfully built:
    iana-etc filesystem pambase tzdata libisl glibc binutils gcc glibc binutils
    gcc clang audit systemd compiler-rt libcap coreutils ca-certificates curl pam
    acl xz elfutils binutils glibc zlib-ng zlib lmdb libxcrypt lib32-libxcrypt
    libunistring libidn2 libtasn1 libnghttp3 libnghttp2 libffi json-c jansson
    brotli bash libgpg-error libgcrypt keyutils bzip2 lz4 zstd gmp nettle mpfr
    libmpc ncurses lib32-ncurses readline sqlite gdbm libedit icu db5.3 perl
    openssl libssh2 libevent libverto linux-api-headers leancrypto libxml2 llvm lld
    libpsl p11-kit libcap-ng util-linux gnutls findutils libngtcp2 e2fsprogs krb5
    libtirpc libnsl libsasl openldap attr go nss
    
    :: Update your sync database and perform a full upgrade before installing any
    individual packages:
    
        pacman -Syyu


=head1 DESCRIPTION

App::BS is a Perl distribution providing a set of integrated build tools and
helpers for already existing tools on Arch Linux and closely-related
distributions. It aids creating installable package files for any repository or
directory containing a valid PKGBUILD, whether sourced from AUR, Arch Linux or
your distribution''s official package repositories, or a local path. Simply
provide a package name or some sort of identifier such as a file within or a
provided shared object to C<bs> with your operation of choice or one of the
operation specific scripts such as C<pkgbuild>, C<pkgdepends>, C<pkgprovides>
C<srcinfo>, etc. and it will search for a matching package base in every enabled
source, with priority determined order defined from your configuration file(s),
environment or CLI arguments. Before any serious operation, the user is
presented each relevant PKGBUILD in a pager (C<vfim>) for review if updated or
being viewed for the first time, and packages are built in a clean CHROOT by
default unless configured otherwise (see: C<--keep-clean>, C<--start-clean>,
C<--makepkg-cleanall>, C<--makechrootpkg-clean>)


=head1 LICENSE

Copyright (C) Ian P Bradley.

This library is free software; you can redistribute it and/or modify
it under the same terms as Perl itself.


=head1 AUTHOR

Ian P Bradley L<mailto:ian.bradley@studiocrabapple.com>
