# Replay Controle - Sistema de Gestão Integrada

## 📋 Visão Geral

Aplicativo mobile-first desenvolvido em Flutter para gestão integrada de estoque, vendas e logística com foco em:
- Controle de inventário em tempo real
- Geração automatizada de etiquetas postais
- Alertas preditivos de reposição
- Integração com API dos Correios

## 🏗️ Arquitetura Técnica

### Stack Principal
- **Framework:** Flutter 3.16+
- **Backend:** Supabase (PostgreSQL)
- **Estado:** Riverpod 2.4+
- **Navegação:** Go Router
- **Banco Local:** Drift (SQLite)
- **Autenticação:** Email/Senha (Supabase Auth)

### Padrão Arquitetural
**Clean Architecture + Feature-First**

```
lib/
├── core/
│   ├── constants/
│   ├── utils/
│   ├── widgets/
│   ├── services/
│   └── theme/
├── features/
│   ├── auth/
│   │   ├── data/ (repositories, datasources)
│   │   ├── domain/ (entities, usecases)
│   │   └── presentation/ (pages, widgets, providers)
│   ├── inventory/
│   ├── sales/
│   ├── logistics/
│   └── alerts/
└── main.dart
```

## 🗄️ Esquema de Banco de Dados

### Tabelas Principais (PostgreSQL)

```sql
-- Perfis de usuário
CREATE TABLE profiles (
  id UUID REFERENCES auth.users(id) PRIMARY KEY,
  email TEXT UNIQUE NOT NULL,
  full_name TEXT,
  role TEXT CHECK (role IN ('admin', 'operator')) DEFAULT 'operator',
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Produtos
CREATE TABLE products (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID REFERENCES auth.users(id) NOT NULL,
  ean_code TEXT UNIQUE,
  name TEXT NOT NULL,
  category TEXT,
  stock_quantity INTEGER DEFAULT 0,
  min_stock_level INTEGER DEFAULT 5,
  cost_price DECIMAL(10,2),
  sale_price DECIMAL(10,2),
  image_url TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Pedidos
CREATE TABLE orders (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID REFERENCES auth.users(id) NOT NULL,
  customer_name TEXT NOT NULL,
  customer_email TEXT,
  customer_phone TEXT,
  customer_address JSONB,
  status TEXT CHECK(status IN ('pending', 'processing', 'shipped', 'delivered', 'cancelled')) DEFAULT 'pending',
  total_amount DECIMAL(10,2),
  shipping_cost DECIMAL(10,2),
  tracking_code TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Itens do Pedido
CREATE TABLE order_items (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  order_id UUID REFERENCES orders(id) ON DELETE CASCADE,
  product_id UUID REFERENCES products(id),
  quantity INTEGER NOT NULL,
  unit_price DECIMAL(10,2) NOT NULL,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Movimentações de Estoque
CREATE TABLE stock_movements (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID REFERENCES auth.users(id) NOT NULL,
  product_id UUID REFERENCES products(id),
  movement_type TEXT CHECK(movement_type IN ('in', 'out', 'adjustment')) NOT NULL,
  quantity INTEGER NOT NULL,
  reference_id UUID,
  notes TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Alertas
CREATE TABLE alerts (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID REFERENCES auth.users(id) NOT NULL,
  product_id UUID REFERENCES products(id),
  alert_type TEXT CHECK(alert_type IN ('low_stock', 'out_of_stock', 'reorder_suggestion')) NOT NULL,
  message TEXT NOT NULL,
  is_read BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
```

## 🔐 Segurança

### Row Level Security (RLS)
```sql
-- Habilitar RLS em todas as tabelas
ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE products ENABLE ROW LEVEL SECURITY;
ALTER TABLE orders ENABLE ROW LEVEL SECURITY;
ALTER TABLE order_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE stock_movements ENABLE ROW LEVEL SECURITY;
ALTER TABLE alerts ENABLE ROW LEVEL SECURITY;

-- Políticas de segurança (usuários só veem seus próprios dados)
CREATE POLICY "Users can view own profile" ON profiles
  FOR ALL USING (auth.uid() = id);

CREATE POLICY "Users can manage own products" ON products
  FOR ALL USING (auth.uid() = user_id);

CREATE POLICY "Users can manage own orders" ON orders
  FOR ALL USING (auth.uid() = user_id);
```

## 📱 Funcionalidades Principais

### Módulo Estoque
- ✅ Cadastro por EAN-13/QR Code + fotografia
- ✅ Dashboard com indicadores de giro e obsolescência
- ✅ Controle de inventário em tempo real
- ✅ Alertas preditivos de reposição
- ✅ Relatórios exportáveis em PDF

### Módulo Vendas
- ✅ Criação de pedidos com reserva automática
- ✅ Integração com API dos Correios
- ✅ Cálculo de fretes em tempo real
- ✅ Gestão de status de pedidos

### Módulo Logística
- ✅ Geração de etiquetas padrão Correios
- ✅ Scanner de códigos via câmera
- ✅ Rastreamento consolidado
- ✅ Dashboard logístico

### Sistema de Alertas
- ✅ Notificações push em tempo real
- ✅ Agrupamento por criticidade
- ✅ Sugestões automáticas de compra

## 🎨 Interface do Usuário

### Navegação Principal
**Bottom Navigation Bar:**
1. **Home** - Dashboard consolidado
2. **Estoque** - Gestão de produtos
3. **Vendas** - Pedidos e clientes
4. **Logística** - Envios e rastreamento
5. **Alertas** - Notificações e avisos

### Design System
- **Tema:** Material Design 3
- **Cores:** Deep Purple + Deep Orange Accent
- **Tipografia:** Inter
- **Componentes:** Customizados para o domínio

## 🔧 Dependências Principais

```yaml
dependencies:
  flutter: ^3.16.0
  supabase_flutter: ^2.0.0
  flutter_riverpod: ^2.4.0
  go_router: ^12.0.0
  drift: ^2.14.0
  sqlite3_flutter_libs: ^0.5.0
  mobile_scanner: ^3.5.0
  pdf: ^3.10.0
  geolocator: ^10.1.0
  cached_network_image: ^3.3.0
  flutter_form_builder: ^9.1.0
  data_table_2: ^2.5.0
```

## 🚀 Roadmap de Desenvolvimento

### Fase 1 (Semanas 1-2): Fundação
- [x] Setup projeto Flutter
- [x] Configuração Supabase
- [ ] Autenticação email/senha
- [ ] Estrutura de navegação
- [ ] Tema e componentes base

### Fase 2 (Semanas 3-4): Módulo Estoque
- [ ] Banco de dados local (Drift)
- [ ] CRUD de produtos
- [ ] Scanner de códigos
- [ ] Upload de imagens
- [ ] Sincronização Supabase

### Fase 3 (Semanas 5-6): Módulo Vendas
- [ ] Criação de pedidos
- [ ] Integração Correios
- [ ] Cálculo de fretes
- [ ] Reserva de estoque
- [ ] Gestão de clientes

### Fase 4 (Semanas 7-8): Módulo Logística
- [ ] Geração de etiquetas
- [ ] Sistema de rastreamento
- [ ] Dashboard logístico
- [ ] Relatórios de envio

### Fase 5 (Semanas 9-10): Alertas e Relatórios
- [ ] Sistema de notificações
- [ ] Relatórios em PDF
- [ ] Dashboard analítico
- [ ] Alertas preditivos

### Fase 6 (Semanas 11-12): Polimento
- [ ] Testes abrangentes
- [ ] Otimizações de performance
- [ ] Ajustes de UX
- [ ] Documentação final

## 🎯 Personas e Casos de Uso

### Persona Ana (Gerente Logística)
- **Necessidades:** Telas técnicas com dados densos
- **Funcionalidades:** Exportação rápida, visão analítica
- **Fluxo Principal:** Monitoramento → Análise → Relatórios

### Persona Carlos (Dono de E-commerce)
- **Necessidades:** Fluxos simplificados
- **Funcionalidades:** Alertas visuais, visão executiva
- **Fluxo Principal:** Dashboard → Alertas → Ações rápidas

## 📊 Critérios de Sucesso

### Performance
- ✅ Tempo de inicialização < 3 segundos
- ✅ Navegação fluida (60 FPS)
- ✅ Sincronização em background

### Usabilidade
- ✅ Fluxo completo de venda em < 5 taps
- ✅ Scanner funcional em 95% dos códigos
- ✅ Offline-first para operações críticas

### Confiabilidade
- ✅ 99.9% uptime
- ✅ Zero perda de dados
- ✅ Recovery automático de falhas

## 🔒 Configuração de Ambiente

### Desenvolvimento (.env-dev)
```env
SUPABASE_URL=https://your-project.supabase.co
SUPABASE_ANON_KEY=your-anon-key
CORREIOS_API_URL=https://api.correios.com.br
CORREIOS_API_KEY=your-correios-key
```

### Produção (.env-prod)
```env
SUPABASE_URL=https://your-prod-project.supabase.co
SUPABASE_ANON_KEY=your-prod-anon-key
CORREIOS_API_URL=https://api.correios.com.br
CORREIOS_API_KEY=your-prod-correios-key
```

## 🧪 Estratégia de Testes

### Cobertura
- **Unit Tests:** Lógica de negócios (usecases, services)
- **Widget Tests:** Componentes customizados
- **Integration Tests:** Fluxos críticos end-to-end
- **Golden Tests:** Consistência visual

### Ferramentas
- Flutter Test (nativo)
- Mockito (mocks)
- Golden Toolkit (testes visuais)
- Integration Test (e2e)

## 📚 Documentação Adicional

- [Guia de Contribuição](CONTRIBUTING.md)
- [Changelog](CHANGELOG.md)
- [API Documentation](docs/api.md)
- [Deployment Guide](docs/deployment.md)

## 🤝 Contribuição

1. Fork o projeto
2. Crie uma branch para sua feature (`git checkout -b feature/AmazingFeature`)
3. Commit suas mudanças (`git commit -m 'Add some AmazingFeature'`)
4. Push para a branch (`git push origin feature/AmazingFeature`)
5. Abra um Pull Request

## 📄 Licença

Este projeto está sob a licença MIT. Veja o arquivo [LICENSE](LICENSE) para mais detalhes.

---

**Desenvolvido com ❤️ usando Flutter + Supabase**