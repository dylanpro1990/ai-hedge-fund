import { Edge, type NodeTypes } from '@xyflow/react';

import { AgentNode } from './components/agent-node';
import { InvestmentReportNode } from './components/investment-report-node';
import { JsonOutputNode } from './components/json-output-node';
import { PortfolioManagerNode } from './components/portfolio-manager-node';
import { PortfolioStartNode } from './components/portfolio-start-node';
import { StockAnalyzerNode } from './components/stock-analyzer-node';
import { type AppNode } from './types';

// Types
export * from './types';

export const initialNodes: AppNode[] = [
  {
    id: 'stock-analyzer-node',
    type: 'stock-analyzer-node',
    position: { x: 0, y: 0 },
    data: {
      name: 'Stock Analyzer',
      description: '输入单只或多只股票代码，并连接到分析师节点生成分析。',
      status: 'Idle',
    },
  },
  {
    id: 'valuation_analyst',
    type: 'agent-node',
    position: { x: 300, y: 25 },
    data: {
      name: 'Valuation Analyst',
      description: '计算内在价值，生成估值交易信号。',
      status: 'Idle',
    },
  },
  {
    id: 'portfolio-manager-node',
    type: 'portfolio-manager-node',
    position: { x: 600, y: 75 },
    data: {
      name: 'Portfolio Manager',
      description: '汇总所有信号，拍板最终交易决策。',
      status: 'Idle',
    },
  },
];

export const initialEdges: Edge[] = [
  { id: 'e1-2', source: 'portfolio-manager-node', target: 'valuation_analyst' },
  { id: 'e2-3', source: 'valuation_analyst', target: 'investment-report-node' },
];

export const nodeTypes = {
  'agent-node': AgentNode,
  'investment-report-node': InvestmentReportNode,
  'json-output-node': JsonOutputNode,
  'portfolio-start-node': PortfolioStartNode,
  'portfolio-manager-node': PortfolioManagerNode,
  'stock-analyzer-node': StockAnalyzerNode,
} satisfies NodeTypes;
