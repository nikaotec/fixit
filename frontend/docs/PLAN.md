# Front-end do App de Ordem de Serviço (OS)

## 1. Visão Geral
Criação do front-end do aplicativo móvel focado em operação em campo (missão crítica). Baseado no Design System "Cobalt Enterprise".

**Design System:**
- Dark Mode.
- Fundo: `#121212`
- Cor Primária: `#0047AB` (Cobalt Blue)
- Badges de Status:
  - Pendente: Outline Amber
  - Em Progresso: Sólido Azul
  - Concluído: Verde
  - Atrasado: Vermelho

## 2. Fluxo de Telas & Funcionalidades de UX Exclusivas

- **Dashboard Reativo**
  - Lista de OS com Skeleton Loading.
  - *Offline Status Indicator*: Indicador global que avisa (mudança de cor) caso o Stitch/App entre em modo cache (offline ou rede ruim).

- **Scanner com Fallback**
  - Interface de scanner de QR Code com botão para controle de Lanterna na própria tela.
  - Fallback: Opção de entrada de texto manual (input) transparente e de fácil acesso se a etiqueta estiver ilegível.

- **Ficha do Ativo (Equipamento)**
  - Integração visual com mapa (`flutter_map`) + *Tile Caching*. 
  - Se offline, usar recurso de renderização local de tiles salvas em cache.

- **Checklist Dinâmico (Deep Clone)**
  - Clonagem rápida a partir de um JSON (template) para a estrutura visual da OS atual.
  - Botões de "Foto Obrigatória" integrados in-line, abrindo a câmera diretamente, eliminando passos extras de navegação.

- **Modo "Mãos Sujas" (Experiência Técnica)**
  - Checkboxes e botões massivos (hitboxes com mínimo de **56dp** ao invés do padrão 48dp).
  - Feedback Tátil (*Haptic Feedback*) de alta intensidade ao interagir e concluir etapas de segurança/listas.
  - Bloqueio de submissão do botão "Concluir OS" até que os *inputs* e fotos obrigatórias sejam providenciados.

## 3. Fase 3: Funcionalidades "Preditivas" e Premium (Pulo do Gato)

Para transformar o app de uma ferramenta "passiva" em uma ferramenta "preditiva", adicionaremos os seguintes pilares:

- **Manutenção Preditiva e Histórico de "Saúde" (Health Score)**
  - Gráfico de "Saúde do Ativo" na tela do equipamento (0 a 100).
  - Algoritmo no Firestore que calcula o MTBF (Mean Time Between Failures).
  - Alerta de "Risco de Falha" sugerindo substituição ou revisão pesada se o intervalo diminuir 20%.

- **Módulo de Orçamento Dinâmico (Peças e Reposição)**
  - Criação de um modelo `QuotationModel` vinculado à OS contendo lista de Peças (Items) e Mão de Obra (Labor).
  - Status do Orçamento: Rascunho, Enviado, Aprovado, Rejeitado (soma automática na OS se aprovado).
  - Interface de Orçamentação "Quick Add" no checklist ao detectar defeito.
  - Preview do Orçamento com opção de envio (WhatsApp/E-mail) e Aprovação Digital do cliente.

- **Motor de Sugestão de Links (Afiliados Inteligentes)**
  - Lógica de Busca Inteligente por Tags (ex: "Compressor"). App gera links dinâmicos para marketplaces globais (Amazon, Mercado Livre) com IDs de afiliados embutidos.
  - Vantagem: Sem necessidade de banco de peças massivo localmente. Uso integrado ao Módulo de Orçamento.

- **Relatórios PDF com "Branding" Profissional (Valor Percebido)**
  - Relatório impresso e compartilhado, gerado **localmente** (100% offline via packages `pdf` e `printing`).
  - **Parecer Técnico por Voz:** O texto ditado pelo técnico vira uma seção de "Conclusão e Recomendações".
  - **Segurança do Documento:** Hash de Verificação no rodapé gerado via ID da OS + Assinatura.
  - Formato limpo: Logo da empresa, fotos 2x2, assinatura com timestamp, e salvar via `ApplicationDocumentsDirectory` para cache rápido.

- **Gamificação e Reputação do Técnico (O Tinder da Manutenção)**
  - Nível de Experiência e Badges ("Especialista", "100 OSs sem atraso").
  - Ranking de favoritos dinâmicos.

## 4. Fase de Orquestração (Implementação Ativa)

Assim que aprovado, ativaremos paralelamente de acordo com a regra de orquestração:
1. `@mobile-developer` / `@frontend-specialist`: Para montar as Views Flutter, temas dark, `flutter_map` caching e layout de botões de 56dp. Preview do PDF Elegante (`pdf` + `printing`), Tela do Ativo com Health Score, e Gamificação.
2. `@backend-specialist` e Integração Stitch/Firebase: Para definir as regras do caching robusto de dados off-line e submissões das fotos. Geração automatizada do Health Score via Cloud Functions.
3. `@test-engineer` / UX Audit: Para checar componentes mínimos (Haptic, contraste #121212 contra fundos, acessibilidade com mãos enluvadas/sujas). Validação do Hash do PDF local.
