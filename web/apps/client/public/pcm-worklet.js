class SmalltalkPcmProcessor extends AudioWorkletProcessor {
  process(inputs) {
    const channel = inputs[0]?.[0];
    if (!channel?.length) return true;
    const ratio = sampleRate / 16000;
    const outputLength = Math.max(1, Math.floor(channel.length / ratio));
    const pcm = new Int16Array(outputLength);
    for (let index = 0; index < outputLength; index += 1) {
      const start = Math.floor(index * ratio);
      const end = Math.min(channel.length, Math.floor((index + 1) * ratio));
      let total = 0;
      for (let sourceIndex = start; sourceIndex < end; sourceIndex += 1) total += channel[sourceIndex];
      const sample = Math.max(-1, Math.min(1, total / Math.max(1, end - start)));
      pcm[index] = sample < 0 ? sample * 32768 : sample * 32767;
    }
    this.port.postMessage(pcm.buffer, [pcm.buffer]);
    return true;
  }
}
registerProcessor("smalltalk-pcm", SmalltalkPcmProcessor);

