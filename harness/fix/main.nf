// Three ways to write the guide's completion handler. params.case picks one.
include { completionEmail; completionSummary } from 'plugin/nf-core-utils'
include { paramsSummaryMap } from 'plugin/nf-schema'

// A: the guide's "after" block, verbatim, in the entry workflow
workflow GUIDE_VERBATIM {
    main:
    def summary_params = paramsSummaryMap(workflow, parameters_schema: 'nextflow_schema.json')
    def multiqc_reports = []
    workflow.onComplete {
        if (params.email || params.email_on_fail) {
            completionEmail(summary_params, params.email, params.email_on_fail, params.plaintext_email, params.outdir, params.monochrome_logs, multiqc_reports)
        }
        completionSummary(params.monochrome_logs)
    }
}

// B: the template's shape (PIPELINE_COMPLETION with take: inputs), with the plugin calls
workflow PIPELINE_COMPLETION {
    take:
    email
    email_on_fail
    plaintext_email
    outdir
    monochrome_logs

    main:
    def summary_params = paramsSummaryMap(workflow, parameters_schema: 'nextflow_schema.json')
    def multiqc_reports = []
    workflow.onComplete {
        if (email || email_on_fail) {
            completionEmail(summary_params, email, email_on_fail, plaintext_email, outdir, monochrome_logs, multiqc_reports)
        }
        completionSummary(monochrome_logs)
    }
}

workflow {
    main:
    if (params.case == 'verbatim') { GUIDE_VERBATIM() }
    if (params.case == 'template_shape') {
        PIPELINE_COMPLETION(params.email, params.email_on_fail, params.plaintext_email, params.outdir, params.monochrome_logs)
    }
    log.info "harness: case=${params.case}"

    // C: the entry workflow's onComplete: section, with params.*
    onComplete:
    if (params.case == 'section') {
        def summary_params = paramsSummaryMap(workflow, parameters_schema: 'nextflow_schema.json')
        if (params.email || params.email_on_fail) {
            completionEmail(summary_params, params.email, params.email_on_fail, params.plaintext_email, params.outdir, params.monochrome_logs, [])
        }
        completionSummary(params.monochrome_logs)
    }
}
