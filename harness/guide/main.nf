// The "after" snippets of docs/migrations/template-utilities.md (#145 @ 8f03b9a), verbatim,
// glued into one pipeline. Glue lines are marked "harness".
include { checkConfigProvided; checkProfileProvided; getWorkflowVersion; dumpParametersToJSON; checkCondaChannels; collectVersions; paramsSummaryMultiqc; methodsDescriptionText; completionEmail; completionSummary; getGenomeAttribute; genomeExistsError; logColours } from 'plugin/nf-core-utils'
include { paramsSummaryMap } from 'plugin/nf-schema' // harness: the guide says it stays from nf-schema

process TOOL { // harness: something that feeds the versions topic
    output:
    tuple val("${task.process}"), val('fastqc'), eval('echo 0.12.1'), topic: versions
    script:
    "true"
}

workflow PIPELINE_INITIALISATION {
    take:
    nextflow_cli_args

    main:
    checkConfigProvided()
    checkProfileProvided(nextflow_cli_args, params.monochrome_logs)
}

workflow {
    main:
    PIPELINE_INITIALISATION(args) // harness
    TOOL() // harness

    def version = getWorkflowVersion()
    dumpParametersToJSON(params.outdir, params)
    def channels_ok = checkCondaChannels()

    def ch_versions_yaml = channel.topic('versions') // harness: name the result
        .toList()
        .map { collected -> collectVersions(collected) }
    ch_versions_yaml.collectFile(name: 'versions.yml', storeDir: "${params.outdir}/pipeline_info") // harness

    def summary_params = paramsSummaryMap(workflow, parameters_schema: 'nextflow_schema.json')
    def summary_yaml = paramsSummaryMultiqc(summary_params)

    def methods_text = methodsDescriptionText(file("${projectDir}/assets/methods_description_template.yml"), [:], [tool_citations: '', tool_bibliography: ''])

    genomeExistsError(params.genome) // from "Genome check and log colours"
    def colours = logColours(params.monochrome_logs)
    def multiqc_reports = [] // harness

    workflow.onComplete {
        if (params.email || params.email_on_fail) {
            completionEmail(summary_params, params.email, params.email_on_fail, params.plaintext_email, params.outdir, params.monochrome_logs, multiqc_reports)
        }
        completionSummary(params.monochrome_logs)
    }

    log.info "harness: version=${version} channels_ok=${channels_ok} summary_yaml=${summary_yaml.readLines().size()} lines methods_text=${methods_text.readLines().size()} lines colours=${colours.size()}"
}
