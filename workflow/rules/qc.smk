rule fastqc:
    input:
        r1="resources/reads/{sample}_1.fastq.gz",
        r2="resources/reads/{sample}_2.fastq.gz"
    output:
        "results/qc/fastqc/{sample}_1_fastqc.zip",
        "results/qc/fastqc/{sample}_2_fastqc.zip"
    log:
        "logs/fastqc/{sample}.log"
    threads: 2
    conda:
        "../envs/qc.yaml"
    shell:
        "fastqc -t {threads} -o results/qc/fastqc {input.r1} {input.r2} > {log} 2>&1"

rule fastp:
    input:
        r1="resources/reads/{sample}_1.fastq.gz",
        r2="resources/reads/{sample}_2.fastq.gz"
    output:
        r1="results/trimmed/{sample}_1.fastq.gz",
        r2="results/trimmed/{sample}_2.fastq.gz",
        json="results/qc/fastp/{sample}.json",
        html="results/qc/fastp/{sample}.html"
    log:
        "logs/fastp/{sample}.log"
    params:
        minlen=config["fastp"]["min_length"]
    threads: 4
    conda:
        "../envs/qc.yaml"
    shell:
        "fastp -i {input.r1} -I {input.r2} -o {output.r1} -O {output.r2} "
        "--length_required {params.minlen} --detect_adapter_for_pe "
        "-j {output.json} -h {output.html} -w {threads} > {log} 2>&1"
