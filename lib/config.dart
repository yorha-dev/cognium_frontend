class ConfigParams {
  String sysPrt;
  String llmProvider;
  String llmServerUrl;
  String llmModel;
  String embdModel;
  String diffusionModel;
  double temp;
  int maxTokens;
  int topK;
  double topP;
  double minP;
  String sttModel;
  String ttsModel;
  String voice;
  double ttsSpeed;

  ConfigParams({
    required this.sysPrt,
    this.llmProvider = 'llamacpp',
    this.llmServerUrl = 'https://api.openai.com/v1',
    required this.llmModel,
    required this.embdModel,
    required this.diffusionModel,
    required this.temp,
    required this.maxTokens,
    required this.topK,
    required this.topP,
    required this.minP,
    required this.sttModel,
    required this.ttsModel,
    required this.voice,
    required this.ttsSpeed,
  });

  Map<String, dynamic> toJson() {
    return {
      'sys_prt': sysPrt,
      'llm_provider': llmProvider,
      'llm_providers': {
        'openai': {'base_url': llmServerUrl.trim()},
      },
      'llm_model': llmModel,
      'embedding_model': embdModel,
      'diffusion_model': diffusionModel,
      'temp': temp,
      'max_tokens': maxTokens,
      'top_k': topK,
      'top_p': topP,
      'min_p': minP,
      'stt_model': sttModel,
      'tts_model': ttsModel,
      'voice': voice,
      'tts_speed': ttsSpeed,
    };
  }
}
