// "Genome attributes and references", after: the line the template has at the top of main.nf
include { getGenomeAttribute } from 'plugin/nf-core-utils'

params.fasta = getGenomeAttribute('fasta')

workflow {
    main:
    log.info "harness: params.fasta=${params.fasta}"
}
