# Where each Koja app comes from. Sourced by rebrand.sh, sync-upstream.sh and secure-upstream.sh.

# The GitHub repository a Koja app is built from (`owner/repo`).
upstream_repo() {
  case "$1" in
    mailcraft) echo UCSLabs/mailcraft ;;
    *) echo "storytold/$1" ;;
  esac
}

# The original app's name, as its own code and installers write it.
original_name() {
  case "$1" in
    wordcraft) echo WordCraft ;; gridcraft) echo GridCraft ;; deckcraft) echo DeckCraft ;;
    pdfcraft) echo PdfCraft ;; photocraft) echo PhotoCraft ;; filmcraft) echo FilmCraft ;;
    soundcraft) echo SoundCraft ;; designcraft) echo DesignCraft ;; figcraft) echo FigCraft ;;
    vectorcraft) echo VectorCraft ;; lightcraft) echo LightCraft ;; effectcraft) echo EffectCraft ;;
    cadcraft) echo CADCraft ;; mailcraft) echo MailCraft ;;
    *) echo "error: unknown Koja app $1" >&2; return 1 ;;
  esac
}
