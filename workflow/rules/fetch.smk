rule fetch_reads:
    output:
        r1="resources/raw/{sample}_1.fastq.gz",
        r2="resources/raw/{sample}_2.fastq.gz"
    log:
        "logs/fetch/{sample}.log"
    params:
        url1=lambda w: samples.loc[w.sample, "fq1_url"],
        url2=lambda w: samples.loc[w.sample, "fq2_url"],
        retry="--tries=5 --waitretry=20 --timeout=60 --retry-on-http-error=429,500,502,503,504"
    conda:
        "../envs/download.yaml"
    shell:
        "wget {params.retry} -q -O {output.r1} {params.url1} > {log} 2>&1 && "
        "wget {params.retry} -q -O {output.r2} {params.url2} >> {log} 2>&1"

rule subsample:
    input:
        r1="resources/raw/{sample}_1.fastq.gz",
        r2="resources/raw/{sample}_2.fastq.gz"
    output:
        r1="resources/reads/{sample}_1.fastq.gz",
        r2="resources/reads/{sample}_2.fastq.gz"
    log:
        "logs/subsample/{sample}.log"
    params:
        n=config["subsample_pairs"],
        seed=100
    conda:
        "../envs/download.yaml"
    shell:
        "seqtk sample -s{params.seed} {input.r1} {params.n} | gzip > {output.r1} 2> {log} && "
        "seqtk sample -s{params.seed} {input.r2} {params.n} | gzip > {output.r2} 2>> {log}"
