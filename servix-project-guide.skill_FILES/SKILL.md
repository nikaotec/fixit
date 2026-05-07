---
name: servix-project-guide
description: Guia técnico completo para o desenvolvimento do aplicativo servix, uma solução de Ordem de Serviço (OS) de "fricção zero" para autônomos. Detalha a arquitetura Flutter, Supabase (Banco de Dados e Realtime), Firebase Auth (Autenticação), n8n, IA local (STT/TTS, SLM, Visão Computacional) e workflows agênticos, incluindo gestão de clientes, produtos, OS, repasse de OS para técnicos favoritos e automação de cobrança/NF-e. Essencial para garantir a consistência e a aderência aos princípios de IA-first e fricção zero durante todo o ciclo de desenvolvimento.
---

# servix Project Guide: Arquitetura de App de OS com IA de Fricção Zero

Este documento serve como o guia técnico definitivo para o desenvolvimento do aplicativo **servix**. Ele consolida a arquitetura completa, as regras de negócio e as diretrizes de implementação de IA, garantindo que o projeto mantenha sua visão de "fricção zero" e automação agêntica ao longo de todo o ciclo de vida.

## 1. Visão Geral do Projeto servix

O servix é um aplicativo móvel de Ordem de Serviço (OS) projetado para autônomos, com o objetivo de eliminar a "dor de cabeça" da burocracia através de uma experiência de usuário de **"fricção zero"**. Ele transforma a entrada manual de dados em interações naturais via voz e visão computacional, e automatiza processos complexos através de workflows agênticos. Um diferencial chave é a capacidade de repassar Ordens de Serviço para uma rede de técnicos favoritos.

## 2. Princípios Fundamentais do servix

1.  **Fricção Zero:** A interação do usuário deve ser mínima e intuitiva, com a IA assumindo a maior parte do trabalho burocrático.
2.  **IA Local-First:** Priorizar o processamento de IA no dispositivo (on-device) para garantir baixa latência, privacidade e funcionalidade offline, essencial para autônomos em campo.
3.  **Workflows Agênticos:** O aplicativo não é uma ferramenta passiva; ele atua como um "agente" que executa tarefas complexas e orquestra processos de forma autônoma.
4.  **IA Vertical:** A inteligência artificial é especializada para o domínio de Ordens de Serviço, entendendo termos técnicos e fluxos de trabalho específicos.
5.  **Colaboração em Rede:** Facilitar o repasse de OS entre autônomos de confiança, expandindo a capacidade de atendimento e a rede de contatos.

## 3. Arquitetura Geral do Sistema

O sistema servix será composto por três camadas principais:

1.  **Frontend (Flutter):** O aplicativo móvel para o autônomo, focado em uma experiência de usuário de "fricção zero" com entrada de voz e visão computacional. Utiliza Firebase Auth para autenticação e o SDK do Supabase para dados.
2.  **Backend (Supabase + n8n):** Supabase como banco de dados NoSQL (via PostgREST) e Realtime, e n8n como orquestrador de automação e integração com serviços externos e APIs de IA.
3.  **Serviços de IA (Local e Nuvem):** Processamento de voz (STT/TTS) e um Small Language Model (SLM) rodando localmente no dispositivo, complementado por APIs de IA em nuvem para tarefas mais complexas (ex: visão computacional avançada, processamento de linguagem natural).

```mermaid
graph TD
    A[Autônomo] -->|Autentica| B1(Firebase Auth)
    A -->|Interage via Voz/Visão| B(App Flutter)
    B -->|Sincroniza Dados| C(Supabase DB/Realtime)
    B -->|Aciona Automações| D(n8n Webhooks)
    D -->|Orquestra Fluxos| E(APIs Externas: WhatsApp, Pagamento, NF-e)
    D -->|Interage com| F(APIs de IA em Nuvem)
    C -->|Gatilhos/Webhooks| D
    B -->|Processamento Local| G(IA Local: STT/TTS, SLM)
    G -->|Dados Processados| B
```

## 4. Arquitetura de Dados (Supabase)

O Supabase será a base de dados principal do servix, utilizando PostgreSQL com as seguintes tabelas e estruturas:

### 4.1. `users` (Tabela de Autônomos)
| Campo | Tipo | Descrição |
| :--- | :--- | :--- |
| `id` | UUID | ID único (chave primária) - Pode ser o mesmo do Firebase Auth |
| `name` | TEXT | Nome completo do autônomo |
| `email` | TEXT | E-mail de contato |
| `phone` | TEXT | Telefone (para WhatsApp Business) |
| `address` | JSONB | Endereço do autônomo (estrutura flexível) |
| `specialty` | TEXT | Área de atuação (ex: 'Eletricista', 'Encanador') |
| `payment_methods` | JSONB | Métodos de pagamento aceitos (Pix, Cartão, etc.) |
| `settings` | JSONB | Preferências do usuário (ex: idioma, notificações) |
| `favorite_technicians` | UUID[] | Lista de IDs de outros autônomos favoritos. |

### 4.2. `clients` (Tabela de Clientes)
| Campo | Tipo | Descrição |
| :--- | :--- | :--- |
| `id` | UUID | ID único (chave primária) |
| `user_id` | UUID | Referência ao `id` do autônomo proprietário |
| `name` | TEXT | Nome do cliente |
| `phone` | TEXT | Telefone do cliente (para WhatsApp) |
| `address` | JSONB | Endereço do cliente |
| `email` | TEXT | E-mail do cliente |

### 4.3. `service_orders` (Tabela de Ordens de Serviço)
| Campo | Tipo | Descrição |
| :--- | :--- | :--- |
| `id` | UUID | ID único (chave primária) |
| `user_id` | UUID | Referência ao `id` do autônomo criador |
| `client_id` | UUID | Referência ao `id` do cliente |
| `status` | TEXT | 'Pendente', 'Agendada', 'Em Andamento', 'Concluída', 'Cancelada', 'Repassada' |
| `description` | TEXT | Descrição detalhada do serviço (transcrita da voz) |
| `items` | JSONB | Lista de produtos/serviços utilizados |
| `total_value` | DECIMAL | Valor total da OS |
| `start_date` | TIMESTAMPTZ | Data e hora de início do serviço |
| `end_date` | TIMESTAMPTZ | Data e hora de término do serviço |
| `location` | POINT | Localização do serviço (longitude, latitude) |
| `notes` | TEXT | Observações adicionais |
| `photos` | TEXT[] | URLs de fotos (antes/depois, peças) |
| `payment_status` | TEXT | 'Aguardando', 'Pago', 'Parcialmente Pago' |
| `invoice_url` | TEXT | URL da nota fiscal gerada |
| `created_at` | TIMESTAMPTZ | Data de criação da OS |
| `updated_at` | TIMESTAMPTZ | Última atualização da OS |
| `assigned_to_id` | UUID | O `id` do autônomo atualmente responsável |
| `reassigned_by_id` | UUID | O `id` do autônomo que repassou a OS |
| `reassignment_history` | JSONB | Histórico de repasses |

### 4.4. `products_services` (Tabela de Catálogo)
| Campo | Tipo | Descrição |
| :--- | :--- | :--- |
| `id` | UUID | ID único (chave primária) |
| `user_id` | UUID | Referência ao `id` do autônomo |
| `name` | TEXT | Nome do produto/serviço |
| `description` | TEXT | Descrição do item |
| `price` | DECIMAL | Preço unitário |
| `unit` | TEXT | Unidade de medida (ex: 'un', 'm', 'kg') |
| `category` | TEXT | Categoria (ex: 'Peças', 'Mão de Obra', 'Insumos') |

## 5. Fluxos de Automação (n8n)

O n8n será o motor de automação do servix, orquestrando as interações entre o app, Supabase e serviços externos. Os fluxos (workflows) serão acionados por webhooks do Flutter ou por gatilhos do Supabase.

### 5.1. Workflow: Criação/Atualização de OS por Voz

1.  **Gatilho:** Webhook do Flutter (quando o autônomo finaliza a descrição por voz).
2.  **Node de IA (Processamento de Linguagem Natural):** Recebe o texto transcrito da voz. Usa um SLM (se local) ou API de PLN (se nuvem) para:
    *   Extrair entidade: Cliente (nome, telefone), tipo de serviço, peças mencionadas, quantidades, datas.
    *   Normalizar dados: Converter "dois metros de fio" para `quantidade: 2, unidade: \'m\', item: \'fio\'`.
3.  **Node Supabase:** Busca cliente existente ou cria novo na tabela `clients`. Busca produtos/serviços na tabela `products_services`. Cria ou atualiza o registro na tabela `service_orders` com os dados extraídos.
4.  **Node de Notificação (Opcional):** Envia notificação para o autônomo confirmando a criação da OS.

### 5.2. Workflow: Agendamento e Comunicação com Cliente via WhatsApp

1.  **Gatilho:** Supabase Realtime/Webhook (quando `service_orders.status` muda para 'Agendada') ou mensagem WhatsApp recebida.
2.  **Node de IA (Processamento de Linguagem Natural):** Se gatilho for WhatsApp, interpreta a intenção do cliente (agendar, reagendar, perguntar sobre OS).
3.  **Node Supabase:** Busca detalhes da OS e do cliente nas tabelas correspondentes.
4.  **Node WhatsApp (API):** Envia mensagem formatada para o cliente:
    *   Confirmação de agendamento.
    *   Lembretes automáticos.
    *   Respostas a perguntas frequentes (via IA).
    *   Link para acompanhamento da OS (se houver portal).

### 5.3. Workflow: Conclusão de OS e Cobrança/NF-e

1.  **Gatilho:** Webhook do Flutter (quando o autônomo marca a OS como \'Concluída\' por voz).
2.  **Node Supabase:** Atualiza `service_orders.status` para 'Concluída' e `payment_status` para 'Aguardando'.
3.  **Node de Pagamento (API):** Gera link de pagamento (ex: Stripe, Mercado Pago) com o `total_value` da OS.
4.  **Node de Nota Fiscal (API):** Se configurado, aciona API de emissão de NF-e, preenchendo com dados da OS e do cliente. Salva `invoice_url` no Supabase.
5.  **Node WhatsApp (API):** Envia mensagem para o cliente com o link de pagamento e, se disponível, o link da NF-e.
6.  **Node Supabase:** Atualiza `service_orders.payment_status` para 'Pago' após confirmação do gateway de pagamento.

### 5.4. Workflow: Visão Computacional (Identificação de Peças/Equipamentos)

1.  **Gatilho:** Webhook do Flutter (quando o autônomo envia uma foto).
2.  **Node de Visão Computacional (API):** Envia a imagem para uma API de IA (ex: Google Cloud Vision, custom model) para:
    *   OCR: Leitura de etiquetas, números de série.
    *   Reconhecimento de objetos: Identificação de peças comuns.
3.  **Node Supabase:** Compara os dados extraídos com a tabela `products_services` do autônomo. Sugere itens e preços para a OS.
4.  **Node de Resposta:** Retorna sugestões para o Flutter, que apresenta ao autônomo para confirmação.

### 5.5. Workflow: Repasse de Ordem de Serviço

1.  **Gatilho:** Webhook do Flutter (quando o autônomo inicia o repasse de uma OS).
    *   **Payload:** `os_id`, `sender_uid`, `target_technician_uid`, `reassignment_reason`.
2.  **Node Supabase (Verificar Favorito):**
    *   Consulta a tabela `users` para o `sender_id`.
    *   Verifica se `target_technician_id` está presente no array `favorite_technicians` do `sender_id`.
    *   **Condição:** Se não for favorito, o workflow é encerrado com uma mensagem de erro para o Flutter.
3.  **Node Supabase (Atualizar OS):**
    *   Atualiza o registro na tabela `service_orders` com o `os_id`:
        *   `assigned_to_id` = `target_technician_id`
        *   `reassigned_by_id` = `sender_id`
        *   Adiciona um registro ao `reassignment_history`.
        *   Atualiza `status` para, por exemplo, 'Repassada' ou 'Agendada (Repasse)'.
4.  **Node Supabase (Obter Dados dos Técnicos):**
    *   Busca os dados completos (`name`, `phone`) do `sender_id` e do `target_technician_id` para as notificações.
5.  **Node WhatsApp (API - Notificação ao Novo Atribuído):**
    *   Envia mensagem para o `target_technician_uid` (via WhatsApp) informando sobre a nova OS repassada, com detalhes e link para o app.
6.  **Node WhatsApp (API - Notificação ao Cliente):**
    *   Opcional: Envia mensagem ao cliente informando que a OS foi repassada para outro técnico (com nome e contato do novo técnico, se permitido).
7.  **Node WhatsApp (API - Notificação ao Remetente):**
    *   Envia mensagem para o `sender_uid` confirmando o repasse da OS.

## 6. Integração de IA Local no Flutter (STT/TTS e SLM)

Para garantir a experiência de "fricção zero" e a funcionalidade offline, a integração de IA local no aplicativo Flutter é crucial. Isso minimiza a dependência da conectividade de rede e melhora a privacidade e a velocidade de resposta.

### 6.1. Speech-to-Text (STT) Local

O componente STT será responsável por transcrever a fala do autônomo em texto, que será então processado para extrair informações da Ordem de Serviço.

*   **Bibliotecas Recomendadas (Flutter):**
    *   **`speech_to_text`:** Plugin popular para integração com APIs nativas de STT (Google Speech Recognizer no Android, SFSpeechRecognizer no iOS). Embora utilize APIs do sistema, muitas vezes oferece processamento offline.
    *   **`vosk_flutter`:** Para um controle mais granular e garantia de processamento 100% offline, pode-se integrar o Vosk, um toolkit de reconhecimento de fala de código aberto. Requer o download de modelos de linguagem para o dispositivo.

*   **Fluxo de Operação:**
    1.  Autônomo inicia a gravação de voz no app.
    2.  O áudio é capturado e enviado para a biblioteca STT local.
    3.  O texto transcrito é retornado ao app.
    4.  Este texto é então passado para o SLM local para extração de entidades ou enviado ao n8n para processamento mais complexo (se online).

### 6.2. Text-to-Speech (TTS) Local

O TTS pode ser usado para fornecer feedback auditivo ao autônomo, como confirmar informações extraídas ou ler instruções.

*   **Bibliotecas Recomendadas (Flutter):**
    *   **`flutter_tts`:** Plugin que utiliza as APIs nativas de TTS do sistema operacional (TextToSpeech no Android, AVSpeechSynthesizer no iOS). Geralmente suporta vozes offline.

*   **Fluxo de Operação:**
    1.  App gera uma resposta textual (ex: "OS criada para Cliente X, valor total Y").
    2.  O texto é enviado para a biblioteca TTS local.
    3.  O áudio é sintetizado e reproduzido para o autônomo.

### 6.3. Small Language Model (SLM) para Extração de Entidades Local

Um SLM rodando localmente no dispositivo é o componente chave para a "inteligência" offline e a extração de dados da fala do autônomo sem depender da nuvem.

*   **Abordagem Recomendada:**
    *   **Modelos Quantizados:** Utilizar modelos de linguagem pequenos e quantizados (ex: versões otimizadas de Llama 3, Phi-3) que podem ser executados eficientemente em dispositivos móveis.
    *   **Frameworks de Inferência:** Integrar frameworks como **`TensorFlow Lite`** ou **`ONNX Runtime`** no Flutter para carregar e executar esses modelos.
    *   **Treinamento/Ajuste Fino (Fine-tuning):** O SLM precisará ser ajustado (fine-tuned) com um dataset específico de Ordens de Serviço do nicho escolhido (ex: termos técnicos de mecânica, eletricidade) para extrair entidades como:
        *   Nome do Cliente
        *   Tipo de Serviço
        *   Peças Utilizadas (com quantidades e unidades)
        *   Valores
        *   Endereços
        *   Datas e Horários

*   **Fluxo de Operação:**
    1.  Texto transcrito pelo STT local é enviado para o SLM local.
    2.  O SLM processa o texto e retorna um JSON estruturado com as entidades extraídas (ex: `{"cliente": "João Silva", "servico": "Troca de compressor", "pecas": [{"nome": "Compressor 12k BTUs", "quantidade": 1}], "valor": 850.00}`).
    3.  O app Flutter utiliza esses dados para pré-preencher os campos da OS, que o autônomo pode revisar e confirmar.

### 6.4. Visão Computacional Local (Opcional/Avançado)

Para a identificação de peças ou leitura de etiquetas, a visão computacional pode ser implementada localmente para tarefas mais simples.

*   **Bibliotecas/Frameworks:**
    *   **`Google ML Kit` (Firebase ML Kit):** Oferece APIs on-device para reconhecimento de texto (OCR), detecção de objetos e reconhecimento de código de barras, que podem ser integradas ao Flutter.
    *   **Modelos Customizados:** Para reconhecimento de peças muito específicas, pode ser necessário treinar um modelo customizado e executá-lo via TensorFlow Lite.

*   **Fluxo de Operação:**
    1.  Autônomo tira uma foto de uma peça ou etiqueta.
    2.  A imagem é processada localmente pelo ML Kit ou modelo customizado.
    3.  Informações como número de série, modelo ou tipo de peça são extraídas.
    4.  Essas informações são usadas para buscar no catálogo de produtos do autônomo ou para sugerir itens para a OS.

## 7. Considerações de Implementação

*   **Tamanho do Aplicativo:** A inclusão de modelos de IA locais aumentará o tamanho do aplicativo. É crucial otimizar os modelos (quantização) e permitir o download sob demanda de modelos de linguagem para diferentes especialidades.
*   **Performance do Dispositivo:** Testar o desempenho em uma variedade de dispositivos móveis para garantir uma experiência fluida, especialmente para o processamento de voz e SLM.
*   **Atualizações de Modelos:** Estabelecer um mecanismo para atualizar os modelos de IA locais sem exigir uma atualização completa do aplicativo, possivelmente via Firebase Remote Config ou um serviço de entrega de modelos.

## 8. Roteiro de Desenvolvimento Proposto

Este roteiro sugere uma abordagem faseada para o desenvolvimento do servix, priorizando a entrega de valor incremental e a validação das funcionalidades de IA.

### Fase 1: MVP (Produto Mínimo Viável) - Foco em Voz e Automação Básica

*   **Objetivo:** Validar a experiência de "fricção zero" com entrada de voz e automação de OS.
*   **Desenvolvimento Frontend (Flutter):**
    *   Autenticação de usuário (Firebase Auth).
    *   CRUD básico de `users`, `clients` e `service_orders` utilizando o cliente Supabase.
    *   Interface de gravação de voz e exibição de texto transcrito.
    *   Integração com biblioteca STT (ex: `speech_to_text` ou `vosk_flutter` para offline).
    *   Envio do texto transcrito para o n8n via webhook.
*   **Desenvolvimento Backend (n8n + Supabase):**
    *   Workflow de criação/atualização de OS por voz (transcrição -> extração de entidades básica -> Supabase).
    *   Integração com uma API de PLN em nuvem (ex: Google Cloud Natural Language, OpenAI GPT) para extração inicial de entidades.
    *   Workflow de notificação de OS via WhatsApp (envio de mensagem simples).
*   **Testes:** Testes de usabilidade com autônomos reais para validar a entrada de voz e a automação básica.

### Fase 2: Refinamento da IA Local e Automação Avançada

*   **Objetivo:** Melhorar a inteligência do app com SLM local e expandir as automações.
*   **Desenvolvimento Frontend (Flutter):**
    *   Integração de SLM local (TensorFlow Lite/ONNX Runtime) para extração de entidades offline.
    *   Interface para revisão e edição dos dados pré-preenchidos pela IA.
    *   Integração com biblioteca TTS (`flutter_tts`) para feedback auditivo.
*   **Desenvolvimento Backend (n8n + Supabase):**
    *   Refinamento do workflow de criação/atualização de OS com o SLM local.
    *   Workflow de agendamento e comunicação com cliente via WhatsApp (com respostas mais inteligentes).
    *   Integração com API de pagamento (ex: Mercado Pago, Stripe) para geração de links de cobrança.
*   **Testes:** A/B testing de diferentes modelos de SLM, otimização de desempenho em dispositivos móveis.

### Fase 3: Visão Computacional, Repasse de OS e Ecossistema Completo

*   **Objetivo:** Adicionar funcionalidades de visão computacional, repasse de OS e completar o ecossistema de automação.
*   **Desenvolvimento Frontend (Flutter):**
    *   Interface para captura de fotos (peças, etiquetas).
    *   Integração com ML Kit (OCR, detecção de objetos) ou modelo customizado local.
    *   Exibição de sugestões de peças/preços baseadas na visão computacional.
    *   Interface para gerenciar `favorite_technicians`.
    *   Funcionalidade de "Repassar OS" com seleção de favoritos.
*   **Desenvolvimento Backend (n8n + Supabase):**
    *   Workflow de visão computacional (processamento de imagem -> sugestão de itens para OS).
    *   Integração com API de emissão de Nota Fiscal Eletrônica (NF-e).
    *   Expansão do catálogo de produtos/serviços com funcionalidades de busca por imagem.
    *   Implementação do Workflow de Repasse de Ordem de Serviço.
*   **Testes:** Validação da precisão da visão computacional, testes de integração de ponta a ponta das funcionalidades de repasse.

## 9. Conclusão

O projeto servix, com sua abordagem de "fricção zero" e IA agêntica, representa um avanço significativo na gestão de Ordens de Serviço para autônomos. Esta Skill serve como um mapa detalhado para o desenvolvimento, garantindo que cada componente e funcionalidade esteja alinhado com a visão original e as melhores práticas de IA. Ao seguir este guia, o desenvolvimento do servix será consistente, eficiente e focado na entrega de valor real ao usuário final.
