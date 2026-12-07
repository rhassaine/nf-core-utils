// Side-by-side: the nf-core template's own helpers (nf-core/tools 9ae33b4, aliased tpl_*)
// and the nf-core-utils plugin functions the migration guide replaces them with.
// Each case writes out/<case>/{tpl,plugin}.* so the runner can diff them.

include { getWorkflowVersion as tpl_getWorkflowVersion; dumpParametersToJSON as tpl_dumpParametersToJSON } from './template/subworkflows/nf-core/utils_nextflow_pipeline'
include { paramsSummaryMultiqc as tpl_paramsSummaryMultiqc; logColours as tpl_logColours; completionSummary as tpl_completionSummary; softwareVersionsToYAML as tpl_softwareVersionsToYAML; checkProfileProvided as tpl_checkProfileProvided; checkConfigProvided as tpl_checkConfigProvided } from './template/subworkflows/nf-core/utils_nfcore_pipeline'
include { getGenomeAttribute as tpl_getGenomeAttribute; genomeExistsError as tpl_genomeExistsError; methodsDescriptionText as tpl_methodsDescriptionText } from './tpl_local.nf'
include { getWorkflowVersion; dumpParametersToJSON; paramsSummaryMultiqc; logColours; completionSummary; collectVersions; checkProfileProvided; checkConfigProvided; getGenomeAttribute; genomeExistsError; methodsDescriptionText } from 'plugin/nf-core-utils'

process TOPIC_TOOLS {
    output:
    tuple val("${task.process}"), val('fastqc'), eval('echo 0.12.1'), topic: versions
    tuple val("${task.process}"), val('multiqc'), eval('echo 1.20'), topic: versions
    tuple val("${task.process}"), val('ten'), eval('echo 1.10'), topic: versions
    tuple val("${task.process}"), val('two'), eval('echo 2.0'), topic: versions

    script:
    "true"
}

process LEGACY_YML {
    output:
    path 'versions.yml', topic: versions

    script:
    """
    printf '"%s":\\n    samtools: 1.20\\n    bwa: 0.7.18\\n' "${task.process}" > versions.yml
    """
}

def save(String name, Object value) {
    def f = file("${params.outdir}/${params.case}/${name}")
    f.parent.mkdirs()
    f.text = value == null ? '<null>' : value.toString()
}

workflow {
    main:
    if (params.case == 'basic') {
        save('tpl.workflow_version', tpl_getWorkflowVersion())
        save('plugin.workflow_version', getWorkflowVersion())

        def summary = [
            'Input/output options': [input: 'samplesheet.csv', outdir: 'results', email: null],
            'Core Nextflow options': [runName: workflow.runName, profile: workflow.profile]
        ]
        save('tpl.params_summary_mqc.yaml', tpl_paramsSummaryMultiqc(summary))
        save('plugin.params_summary_mqc.yaml', paramsSummaryMultiqc(summary))

        save('tpl.colours_mono', tpl_logColours(true))
        save('plugin.colours_mono', logColours(true))
        save('tpl.colours_colour', tpl_logColours(false))
        save('plugin.colours_colour', logColours(false))
        save('plugin.colours_text_false', logColours('false'))

        save('tpl.genome_fasta', tpl_getGenomeAttribute('fasta'))
        save('plugin.genome_fasta', getGenomeAttribute('fasta'))
        save('tpl.genome_missing_attr', tpl_getGenomeAttribute('bowtie2'))
        save('plugin.genome_missing_attr', getGenomeAttribute('bowtie2'))

        def methods = file("${projectDir}/assets/methods_description_template.yml")
        save('tpl.methods_mqc.yaml', tpl_methodsDescriptionText(methods))
        save('plugin.methods_mqc.yaml', methodsDescriptionText(methods, [:], [tool_citations: '', tool_bibliography: '']))
        save('plugin-no-override.methods_mqc.yaml', methodsDescriptionText(methods))

        save('tpl.config_provided', tpl_checkConfigProvided())
        save('plugin.config_provided', checkConfigProvided())

        tpl_dumpParametersToJSON("${params.outdir}/basic/tpl_dump")
        dumpParametersToJSON("${params.outdir}/basic/plugin_dump", params)
    }

    if (params.case == 'versions') {
        TOPIC_TOOLS()
        LEGACY_YML()
        def ch_versions = channel.empty()

        // template: workflows/pipeline.nf at 9ae33b4, verbatim apart from the file name
        def topic_versions = channel.topic("versions")
            .distinct()
            .branch { entry ->
                versions_file: entry instanceof Path
                versions_tuple: true
            }

        def topic_versions_string = topic_versions.versions_tuple
            .map { process, tool, version ->
                [ process[process.lastIndexOf(':')+1..-1], "  ${tool}: ${version}" ]
            }
            .groupTuple(by:0)
            .map { process, tool_versions ->
                tool_versions.unique().sort()
                "${process}:\n${tool_versions.join('\n')}"
            }

        tpl_softwareVersionsToYAML(ch_versions.mix(topic_versions.versions_file))
            .mix(topic_versions_string)
            .collectFile(storeDir: "${params.outdir}/versions", name: 'tpl.versions.yml', sort: true, newLine: true)

        // plugin: the guide's "after" block
        channel.topic('versions')
            .toList()
            .map { collected -> collectVersions(collected) }
            .collectFile(storeDir: "${params.outdir}/versions", name: 'plugin.versions.yml')
    }

    // these throw: one engine per run, the runner keeps the log
    if (params.case == 'genome_tpl')     { tpl_genomeExistsError() }
    if (params.case == 'genome_plugin')  { genomeExistsError(params.genome) }
    if (params.case == 'profile_tpl')    { tpl_checkProfileProvided(args) }
    if (params.case == 'profile_plugin') { checkProfileProvided(args, params.monochrome_logs) }

    onComplete:
    if (params.case == 'basic') {
        tpl_completionSummary(true)
        completionSummary(true)
    }
}
