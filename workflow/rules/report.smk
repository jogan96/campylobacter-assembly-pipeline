rule multiqc:
    input:
        expand("results/qc/fastqc/{sample}_1_fastqc.zip", sample=SAMPLES),
        expand("results/qc/fastp/{sample}.json", sample=SAMPLES),
        expand("results/quast/{sample}/report.tsv", sample=SAMPLES)
    output:
        "results/qc/multiqc_report.html"
    log:
        "logs/multiqc.log"
    conda:
        "../envs/qc.yaml"
    shell:
        "multiqc results -o results/qc --force > {log} 2>&1"
