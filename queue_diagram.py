import matplotlib.pyplot as plt
import matplotlib.patches as patches

def draw_queue_comparison():
    # Adjusted figure height and tightened subplots to balance middle spacing
    fig = plt.figure(figsize=(12, 6.5), dpi=100)

    # Main title
    fig.suptitle('Queue Visualisation: Linear vs. Circular', fontsize=22, fontweight='bold', y=0.98)

    # Common styling
    box_color_occupied = '#3498db'  # Blue
    box_color_empty = '#ecf0f1'     # Light Gray
    text_color_occupied = 'white'
    text_color_empty = '#7f8c8d'
    pointer_color = '#e74c3c'       # Red
    edge_color = '#2c3e50'          # Dark Blue/Grey

    # ==========================================
    # 1. Linear Queue Subplot (Top)
    # ==========================================
    ax1 = fig.add_subplot(2, 1, 1)

    # Section title positioned right above the index labels
    ax1.text(2.5, 1.45, "1. Linear Queue (Full)", fontsize=18, fontweight='bold',
             ha='center', va='bottom', color='#2c3e50')

    ax1.axis('off')
    ax1.set_xlim(-1, 6)
    ax1.set_ylim(-0.8, 2.0)

    linear_data = [None, None, 'A', 'B', 'C']
    num_cells = len(linear_data)
    cell_width = 1.0
    start_x = 0

    # Draw cells and data
    for i in range(num_cells):
        x = start_x + i * cell_width

        is_occupied = linear_data[i] is not None
        facecolor = box_color_occupied if is_occupied else box_color_empty
        textcolor = text_color_occupied if is_occupied else text_color_empty
        content = f"[{linear_data[i]}]" if is_occupied else "---"

        # Draw Rectangle (Cell)
        rect = patches.Rectangle((x, 0), cell_width, 1.0, linewidth=2,
                                edgecolor=edge_color, facecolor=facecolor)
        ax1.add_patch(rect)

        # Index Label tight to top of box
        ax1.text(x + cell_width/2, 1.08, f"Index [{i}]", ha='center', va='bottom', fontsize=12, fontweight='bold')

        # Draw Content Text
        ax1.text(x + cell_width/2, 0.5, content, ha='center', va='center', fontsize=16, fontweight='bold', color=textcolor)

    # Define Pointer Positions
    front_idx_lin = 2
    rear_idx_lin = 4

    # Draw Front Pointer
    ax1.annotate('front', xy=(front_idx_lin + cell_width/2, 0), xytext=(front_idx_lin + cell_width/2, -0.65),
                arrowprops=dict(facecolor=pointer_color, edgecolor=pointer_color, shrink=0.05, width=2, headwidth=10),
                ha='center', va='top', fontsize=14, fontweight='bold', color=pointer_color)

    # Draw Rear Pointer
    ax1.annotate('rear', xy=(rear_idx_lin + cell_width/2, 0), xytext=(rear_idx_lin + cell_width/2, -0.65),
                arrowprops=dict(facecolor=pointer_color, edgecolor=pointer_color, shrink=0.05, width=2, headwidth=10),
                ha='center', va='top', fontsize=14, fontweight='bold', color=pointer_color)

    # Status Label
    ax1.text(5.2, 0.5, "<-- FULL!\nCannot add more items.", ha='left', va='center', fontsize=14, color=pointer_color, fontweight='bold')

    # ==========================================
    # 2. Circular Queue Subplot (Bottom)
    # ==========================================
    ax2 = fig.add_subplot(2, 1, 2)

    # Section title positioned right above the index labels
    ax2.text(2.5, 1.45, "2. Circular Queue (Not Full - Wrapped)", fontsize=18, fontweight='bold',
             ha='center', va='bottom', color='#2c3e50')

    ax2.axis('off')
    ax2.set_xlim(-1, 6)
    ax2.set_ylim(-0.8, 2.0)

    circular_data = ['D', None, 'A', 'B', 'C']
    num_cells_circ = len(circular_data)

    # Draw cells and data
    for i in range(num_cells_circ):
        x = start_x + i * cell_width

        is_occupied = circular_data[i] is not None
        facecolor = box_color_occupied if is_occupied else box_color_empty
        textcolor = text_color_occupied if is_occupied else text_color_empty
        content = f"[{circular_data[i]}]" if is_occupied else "---"

        # Draw Rectangle (Cell)
        rect = patches.Rectangle((x, 0), cell_width, 1.0, linewidth=2,
                                edgecolor=edge_color, facecolor=facecolor)
        ax2.add_patch(rect)

        # Index Label tight to top of box
        ax2.text(x + cell_width/2, 1.08, f"Index [{i}]", ha='center', va='bottom', fontsize=12, fontweight='bold')

        # Draw Content Text
        ax2.text(x + cell_width/2, 0.5, content, ha='center', va='center', fontsize=16, fontweight='bold', color=textcolor)

    # Define Pointer Positions
    front_idx_circ = 2
    rear_idx_circ = 0

    # Draw Front Pointer
    ax2.annotate('front', xy=(front_idx_circ + cell_width/2, 0), xytext=(front_idx_circ + cell_width/2, -0.65),
                arrowprops=dict(facecolor=pointer_color, edgecolor=pointer_color, shrink=0.05, width=2, headwidth=10),
                ha='center', va='top', fontsize=14, fontweight='bold', color=pointer_color)

    # Draw Rear Pointer
    ax2.annotate('rear', xy=(rear_idx_circ + cell_width/2, 0), xytext=(rear_idx_circ + cell_width/2, -0.65),
                arrowprops=dict(facecolor=pointer_color, edgecolor=pointer_color, shrink=0.05, width=2, headwidth=10),
                ha='center', va='top', fontsize=14, fontweight='bold', color=pointer_color)

    # Status Label
    ax2.text(5.2, 0.5, "<-- NOT FULL!\nNew item 'D' wraps to index 0.", ha='left', va='center', fontsize=14, color='#27ae60', fontweight='bold')

    # Reduced hspace and tight figure dimensions to pull sections closer together
    plt.subplots_adjust(hspace=0.25, top=0.90, bottom=0.05)

    plt.show()

if __name__ == "__main__":
    draw_queue_comparison()