# Rebrands customer-visible text from ArtCraft's Craft apps to Kojalytics' Koja apps.
#   perl -pi visible_rename.pl FILES        whole lines (installer files, translation catalogs)
#   KOJA_CODE=1 perl -pi visible_rename.pl  only inside string literals (Rust and Kotlin code)
# The original copyright lines stay as the license requires.
#
# KOJA_NAMES=1 (rebrand.sh sets it for an app named as on kojalytics.com, "Koja Write"): the apps get
# the website's names and code is read a whole file at a time. Without it the earlier rules stay
# (WordCraft → WordKoja, code line by line), so an app not switched over yet syncs as before.
use strict;
use warnings;

my $NAMES = $ENV{KOJA_NAMES};
# A text can span lines ("…\<newline>…", r#"…"#).
BEGIN { undef $/ if $ENV{KOJA_CODE} && $ENV{KOJA_NAMES} }

# The apps' names as kojalytics.com has them, by the word before "Craft" (WordCraft, once WordKoja).
my %KOJA = (
    Photo => 'Koja Photo', Vector => 'Koja Vector', Film => 'Koja Video', Light => 'Koja RAW',
    Pdf => 'Koja PDF', Effect => 'Koja Motion', Design => 'Koja Layout', Word => 'Koja Write',
    Deck => 'Koja Present', Grid => 'Koja Tables', CAD => 'Koja CAD', Sound => 'Koja Audio',
    Fig => 'Koja Interface',
);
my %ORIGINAL = map { (substr($KOJA{$_}, 5) => "${_}Craft") } keys %KOJA;
my $APPS = join '|', sort keys %KOJA;

# KOJA_KEEP (rebrand.sh: brand/patches/<id>.keep): texts, as the source writes them, that name a file
# or folder the rules below can't tell from a name ("EffectKoja Auto-Save" beside every project).
# They keep the one-word name, also where an update brings them back as "EffectCraft …".
our (@KEEP, @held);
BEGIN {
    if ($ENV{KOJA_NAMES} && $ENV{KOJA_KEEP} && open my $fh, '<', $ENV{KOJA_KEEP}) {
        local $/ = "\n";
        while (my $l = <$fh>) {
            chomp $l;
            next if $l =~ /^\s*(?:#|$)/;
            (my $re = quotemeta $l) =~ s/(\w+)Koja/$1(?:Craft|Koja)/g;
            push @KEEP, [qr/$re/, $l];
        }
    }
}
sub hold { my $s = shift; for my $k (@KEEP) { $s =~ s/$k->[0]/push @held, $k->[1]; "\x02$#held\x02"/ge } $s }
sub release { my $s = shift; $s =~ s/\x02(\d+)\x02/$held[$1]/g; $s }

# rb(text, is the argument of .join(…), storage_dir(…) or prefs_path_for(…)): the rename of one text.
sub rb {
    my ($s, $join) = @_;
    $s =~ s/ai\.storyteller\./com.kojalytics./g;
    $s =~ s/\bai\.storyteller\b/com.kojalytics/g;
    $s =~ s/getartcraft\.com/kojalytics.com/g;
    $s =~ s{https://discord\.gg/artcraft}{$ENV{KOJALYTICS_DISCORD}}g if $ENV{KOJALYTICS_DISCORD};
    $s =~ s/storytold(?!\/craft-fonts)/Kojalytics/g;   # craft-fonts stays ArtCraft's (open fonts, build input)
    # "the ArtCraft team" is the attribution the license requires: it keeps its name.
    $s =~ s/ArtCraft(?! [Tt]eam)/Kojalytics/g;
    $s =~ s/Craft App Suite/Koja App Suite/g;
    if ($NAMES) {
        # Folders and files keep the one-word name the apps shipped with, or customers lose what is
        # in them and other apps stop finding them: settings, recovery files and dictionaries
        # (…/WordKoja, .join("WordKoja")), Program Files\WordKoja, WordKoja.app and its executable,
        # ProgIDs (PdfKoja.Document, no space allowed).
        # (A folder or file named after the app, "VectorKoja Templates" in Documents, too.)
        return "\"$1Koja$2\"" if $join && $s =~ /^"($APPS)(?:Craft|Koja)((?: [^"]*)?)"$/;
        # The name Windows has the app registered under (RegisteredApplications, and the Settings
        # link to its Default apps page) is an id like a ProgID: Windows shows ApplicationName.
        $s =~ s{(registeredAppMachine=|Key="Software\\RegisteredApplications" Name=")($APPS)(?:Craft|Koja)\b}{$1\x01$2\x01}g;
        $s =~ s{(?<=[/\\])($APPS)(?:Craft|Koja)\b}{\x01$1\x01}g;
        # (\b0 after the name ends bold in RTF, the installer's license text: no folder.)
        $s =~ s{\b($APPS)(?:Craft|Koja)(?=/|\\(?!b0\b)|\.(?:app|exe|icns|AppDir)\b|\.[A-Z])}{\x01$1\x01}g;
        # The names as on kojalytics.com: WordCraft (and WordKoja, its earlier Koja name) is Koja Write.
        # A word ending straight after the name (Hungarian WordCraftban) gets a hyphen: Koja Write-ban.
        $s =~ s/\b($APPS)(?:Craft|Koja)(?=[a-zäöüõ])/$KOJA{$1}-/g;
        $s =~ s/\b($APPS)(?:Craft|Koja)\b/$KOJA{$1}/g;
        $s =~ s/\x01(\w+)\x01/$1Koja/g;
        # The license requires naming the original: "Based on WordCraft by the ArtCraft team".
        $s =~ s/(Based on|Original) Koja (\w+) by the (?:Kojalytics|ArtCraft) team/exists $ORIGINAL{$2} ? "$1 $ORIGINAL{$2} by the ArtCraft team" : $&/ge;
        $s =~ s/Basiert auf Koja (\w+) vom (?:Kojalytics|ArtCraft)-Team/exists $ORIGINAL{$1} ? "Basiert auf $ORIGINAL{$1} vom ArtCraft-Team" : $&/ge;
    } else {
        $s =~ s/\b($APPS)Craft(?=\b|[a-zäöüõ])/$1Koja/g;
        $s =~ s/Based on (\w+)Koja by the (?:Kojalytics|ArtCraft) team/Based on $1Craft by the ArtCraft team/g;
    }
    # MailCraft (UCS Labs) is Koja Mail. Its copyright holders ("the MailCraft contributors",
    # "the MailCraft authors") and the attribution ("Based on MailCraft") keep the name.
    $s =~ s/\bio\.github\.billsecond\.mailcraft\b/com.kojalytics.mailcraft/g;
    $s =~ s{(https?)://(?:www\.)?mailcraft\.work(?:/[^\s"'<>)\\]*)?}{$1://www.kojalytics.com/koja-apps}g;
    $s =~ s/\bmailcraft\.work\b/kojalytics.com/g;
    $s =~ s{github\.com/(?i:UCSLabs|UCS-Care-Group)/(?i:mailcraft)\b}{github.com/Kojalytics/mailcraft}g;
    # Mail headers (X-MailCraft-…) and the mailbox file's magic ("MailCraft index\n") are protocol and
    # file format, not text: they keep the name, or sync and opening existing mailboxes break.
    $s =~ s/(?<!X-)(?:\b|(?<=\\n))MailCraft\b(?! contributors| authors| index\\n)/Koja Mail/g;
    $s =~ s/Based on Koja Mail\b/Based on MailCraft/g;
    $s =~ s/Basiert auf Koja Mail\b/Basiert auf MailCraft/g;
    return $s;
}

# Copyright lines name the original authors.
sub copyright {
    my $l = shift;
    return $l unless $l =~ /Copyright|©/ && $l =~ /Kojalytics Team|Koja \w+ contributors|\w+Koja contributors/;
    $l =~ s/Kojalytics Team/ArtCraft Team/g;
    $l =~ s/\b(\w+)Koja contributors/$1Craft contributors/g;
    $l =~ s/\bKoja (\w+) contributors/exists $ORIGINAL{$1} ? "$ORIGINAL{$1} contributors" : $&/ge;
    return $l;
}

our $file_key;   # whether the line before was an Info.plist key that names a file (installer files)
if ($ENV{KOJA_CODE} && $NAMES) {
    # Only text in string literals changes. Comments, byte strings (b"…": file formats and
    # protocols) and char literals ('"', which must not open a string) are passed over whole.
    # In tests (KOJA_TESTS) byte strings follow too: there they check what the code writes.
    my $bytes = $ENV{KOJA_TESTS} ? '(?!)' : '';
    $_ = hold($_);
    s{
        (?<keep>
            //[^\n]* | /\*.*?\*/
          | (?<![\w])b$bytes(?: r(?<h1>\#*)".*?"\k<h1> | "(?:[^"\\]|\\.)*" | '(?:[^'\\]|\\.)' )
          | '(?:[^'\\\n]|\\[^\n]{1,10}?)'
        )
      | (?<join> (?:\.join|\bstorage_dir|\bprefs_path_for)\(\s* )? (?<text> (?<![\w])b?r(?<h2>\#*)".*?"\k<h2> | "(?:[^"\\]|\\.)*" )
    }{ defined $+{text} ? ($+{join} // '') . rb($+{text}, defined $+{join}) : $+{keep} }gsex;
    $_ = release($_);
    s/^(.*)$/copyright($1)/gme;
} elsif ($ENV{KOJA_CODE}) {
    s/("(?:[^"\\]|\\.)*")/rb($1)/ge;
    $_ = copyright($_);
} elsif ($NAMES && ($file_key || /Id="INSTALLFOLDER"|<key>CFBundle(?:Executable|IconFile)<\/key>\s*<string>/)) {
    # The bundle's executable and icon file and the Windows install folder are files and folders.
    $file_key = 0;
    $_ = copyright($_);
} else {
    $file_key = $NAMES && /<key>CFBundle(?:Executable|IconFile)<\/key>\s*$/;
    $_ = release(copyright(rb(hold($_))));
}
